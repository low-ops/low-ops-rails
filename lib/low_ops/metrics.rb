require "prometheus/client"
require "monitor"

module LowOps
  module Metrics
    module_function

    REGISTRY = Prometheus::Client.registry

    HTTP_REQUEST_DURATION = REGISTRY.histogram(
      :http_request_duration_seconds,
      docstring: "HTTP request duration in seconds",
      labels: %i[method path status],
      buckets: [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10]
    )

    HTTP_ACTIVE_REQUESTS = REGISTRY.gauge(
      :http_active_requests,
      docstring: "Number of in-flight HTTP requests"
    )

    HTTP_ERRORS_TOTAL = REGISTRY.counter(
      :http_errors_total,
      docstring: "Total HTTP error responses",
      labels: %i[method path status]
    )

    USERS_CREATED_TOTAL = REGISTRY.counter(
      :users_created_total,
      docstring: "Total users created"
    )

    @started = false
    @lock = Monitor.new

    def start_metrics_server
      @lock.synchronize do
        return if @started

        port = Integer(ENV.fetch("METRICS_PORT", "8001"))
        Thread.new do
          require "webrick"
          require "prometheus/client/formats/text"

          server = WEBrick::HTTPServer.new(
            Port: port,
            BindAddress: "0.0.0.0",
            Logger: WEBrick::Log.new($stderr, WEBrick::BasicLog::FATAL),
            AccessLog: []
          )
          server.mount_proc "/metrics" do |_req, res|
            res.status = 200
            res["Content-Type"] = Prometheus::Client::Formats::Text::CONTENT_TYPE
            res.body = Prometheus::Client::Formats::Text.marshal(REGISTRY)
          end
          server.start
        end
        @started = true
      end
    rescue Errno::EADDRINUSE
      @started = true
    end

    def normalize_path(path)
      parts = path.to_s.delete_prefix("/").split("/")
      normalized = parts.map { |part| part.match?(/\A\d+\z/) ? ":id" : part }
      normalized.empty? ? "/" : "/#{normalized.join('/')}"
    end
  end

  class MetricsMiddleware
    SKIP_PATHS = %w[/ready /ready/].freeze

    def initialize(app)
      @app = app
    end

    def call(env)
      path_info = env["PATH_INFO"].to_s
      return @app.call(env) if SKIP_PATHS.include?(path_info)

      path = Metrics.normalize_path(path_info)
      method = env["REQUEST_METHOD"].to_s
      Metrics::HTTP_ACTIVE_REQUESTS.increment
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      status = "500"

      begin
        status, headers, body = @app.call(env)
        status = status.to_s
        [ status, headers, body ]
      ensure
        duration = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
        Metrics::HTTP_ACTIVE_REQUESTS.decrement
        Metrics::HTTP_REQUEST_DURATION.observe(
          duration,
          labels: { method: method, path: path, status: status }
        )
        if status.start_with?("4", "5") && status != "404"
          Metrics::HTTP_ERRORS_TOTAL.increment(
            labels: { method: method, path: path, status: status }
          )
        end
      end
    end
  end
end

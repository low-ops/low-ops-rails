module LowOps
  module Otel
    module_function

    def setup!
      endpoint = Env.fetch("OTEL_EXPORTER_OTLP_ENDPOINT")
      return if endpoint.empty?

      service_name = Env.fetch("OTEL_SERVICE_NAME")
      service_name = "low-ops-rails" if service_name.empty?

      require "opentelemetry/sdk"
      require "opentelemetry/exporter/otlp"
      require "opentelemetry/instrumentation/all"

      OpenTelemetry::SDK.configure do |c|
        c.service_name = service_name
        c.use_all
      end

      Rails.logger.info("OpenTelemetry tracing enabled (service=#{service_name})")
    rescue StandardError => e
      Rails.logger.warn("OpenTelemetry setup failed: #{e.message}")
    end
  end
end

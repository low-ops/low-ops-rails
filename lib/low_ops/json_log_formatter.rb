require "json"
require "time"

module LowOps
  class JsonLogFormatter < ::Logger::Formatter
    def call(severity, _time, _progname, msg)
      payload = {
        timestamp: Time.now.utc.strftime("%Y-%m-%dT%H:%M:%SZ"),
        level: severity.to_s.downcase,
        message: msg2str(msg)
      }
      payload.merge!(trace_context)
      payload[:exception] = format_exception(msg) if msg.is_a?(Exception)
      "#{payload.compact.to_json}\n"
    end

    private

    def trace_context
      return {} unless defined?(OpenTelemetry)

      span = OpenTelemetry::Trace.current_span
      ctx = span.context
      return {} unless ctx.valid?

      {
        trace_id: format("%032x", ctx.trace_id),
        span_id: format("%016x", ctx.span_id)
      }
    rescue StandardError
      {}
    end

    def format_exception(msg)
      if msg.respond_to?(:full_message)
        msg.full_message(highlight: false, order: :top)
      else
        msg.to_s
      end
    end
  end
end

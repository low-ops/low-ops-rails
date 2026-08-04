require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"

Bundler.require(*Rails.groups)

require_relative "../app/middleware/no_cache_middleware"
require_relative "../lib/low_ops/json_log_formatter"
require_relative "../lib/low_ops/metrics"

module LowOpsRails
  class Application < Rails::Application
    config.load_defaults 8.1
    config.autoload_lib(ignore: %w[assets tasks])

    config.api_only = false
    config.generators.system_tests = nil
    config.time_zone = "UTC"
    config.active_record.default_timezone = :utc

    config.middleware.use LowOps::MetricsMiddleware
    config.middleware.use NoCacheMiddleware
  end
end

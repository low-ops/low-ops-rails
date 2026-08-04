require "active_support/core_ext/integer/time"

Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = true
  config.consider_all_requests_local = false
  config.action_controller.perform_caching = true
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  config.log_tags = [ :request_id ]
  logger = ActiveSupport::Logger.new($stdout)
  logger.formatter = LowOps::JsonLogFormatter.new
  config.logger = ActiveSupport::TaggedLogging.new(logger)
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")
  config.silence_healthcheck_path = "/ready"
  config.active_support.report_deprecations = false
  config.i18n.fallbacks = true
  config.active_record.dump_schema_after_migration = false
  config.active_record.attributes_for_inspect = [ :id ]

  config.secret_key_base =
    ENV["SECRET_KEY"].presence ||
    ENV["SECRET_KEY_BASE"].presence ||
    "rails-insecure-your-secret-key-here"
  config.hosts.clear
  config.force_ssl = false
end

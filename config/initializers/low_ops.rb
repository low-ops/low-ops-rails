Rails.application.config.after_initialize do
  next if defined?(Rails::Console) && ARGV.include?("assets:precompile")
  next if File.basename($PROGRAM_NAME) == "rake" && ARGV.any? { |arg| arg.start_with?("assets:") }

  LowOps::Database.init!
  LowOps::S3.init!
  Users::Store.log_backend_mode
end

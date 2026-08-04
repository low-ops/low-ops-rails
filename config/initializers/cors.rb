require "low_ops/env"

if LowOps::Env.fetch("APPLICATION_URL").present? || LowOps::Env.debug_enabled?
  Rails.application.config.middleware.insert_before 0, Rack::Cors do
    allow do
      application_url = LowOps::Env.fetch("APPLICATION_URL")

      if application_url.present?
        origins application_url
      else
        origins "*"
      end

      resource "*",
        headers: :any,
        methods: %i[get post put patch delete options head]
    end
  end
end

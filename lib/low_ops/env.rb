module LowOps
  module Env
    module_function

    def fetch(key)
      ENV.fetch(key, "").to_s.strip
    end

    def present?(key)
      !fetch(key).empty?
    end

    def boolean(value)
      return false if value.nil? || value.to_s.strip.empty?

      %w[1 true yes on].include?(value.to_s.strip.downcase)
    end

    def debug_enabled?
      return true unless ENV.key?("DEBUG")

      boolean(ENV["DEBUG"])
    end
  end
end

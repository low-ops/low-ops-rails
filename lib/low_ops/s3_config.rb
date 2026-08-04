require "uri"

module LowOps
  module S3Config
    MENDIX_S3_SERVICE = "com.mendix.storage.s3"
    AWS_REGION_PATTERN = /\A[a-z]{2}(?:-[a-z]+)+-\d+\z/

    module_function

    def parse_bucket_config(raw)
      normalized = raw.to_s.strip.delete_prefix("/").delete_suffix("/")
      return { bucket: "", prefix: "" } if normalized.empty?

      slash_index = normalized.index("/")
      return { bucket: normalized, prefix: "" } unless slash_index

      {
        bucket: normalized[0...slash_index],
        prefix: normalized[(slash_index + 1)..].to_s.delete_prefix("/").delete_suffix("/")
      }
    end

    def normalize_endpoint(raw)
      trimmed = raw.to_s.strip.delete_suffix("/")
      return trimmed if trimmed.empty?
      return trimmed if trimmed.match?(%r{\Ahttps?://}i)

      "https://#{trimmed}"
    end

    def likely_aws_region?(value)
      return false if value.to_s.strip.empty?

      value.to_s.strip.match?(AWS_REGION_PATTERN)
    end

    def extract_region_from_endpoint(endpoint)
      host = URI.parse(normalize_endpoint(endpoint)).host.to_s.downcase
      return "" if host.empty?

      match = host.match(/\.s3[.-]([a-z0-9-]+)\.amazonaws\.com\z/) ||
              host.match(/\As3[.-]([a-z0-9-]+)\.amazonaws\.com\z/)
      if match && match[1] != "dualstack" && likely_aws_region?(match[1])
        return match[1]
      end

      return "us-east-1" if host == "s3.amazonaws.com" || host.end_with?(".s3.amazonaws.com")

      ""
    rescue URI::InvalidURIError
      ""
    end

    def resolve_region(endpoint)
      [
        Env.fetch("S3_REGION"),
        Env.fetch("AWS_REGION"),
        Env.fetch("AWS_DEFAULT_REGION"),
        Env.fetch("S3_SERVICE_NAME")
      ].each do |candidate|
        return candidate if likely_aws_region?(candidate)
      end

      extracted = extract_region_from_endpoint(endpoint)
      extracted.empty? ? "us-east-1" : extracted
    end

    def configured?
      service_name = Env.fetch("S3_SERVICE_NAME")
      if service_name.start_with?("com.mendix.storage.") && service_name != MENDIX_S3_SERVICE
        return false
      end

      Env.present?("S3_ACCESS_KEY_ID") &&
        Env.present?("S3_SECRET_ACCESS_KEY") &&
        Env.present?("S3_BUCKET_NAME") &&
        Env.present?("S3_ENDPOINT")
    end

    def resolve
      return nil unless configured?

      endpoint = normalize_endpoint(Env.fetch("S3_ENDPOINT"))
      parts = parse_bucket_config(Env.fetch("S3_BUCKET_NAME"))
      service_name = Env.fetch("S3_SERVICE_NAME")
      service_name = "s3" if service_name.empty?

      {
        access_key_id: Env.fetch("S3_ACCESS_KEY_ID"),
        secret_access_key: Env.fetch("S3_SECRET_ACCESS_KEY"),
        bucket: parts[:bucket],
        prefix: parts[:prefix],
        endpoint: endpoint,
        region: resolve_region(endpoint),
        force_path_style: !endpoint.include?("amazonaws.com"),
        perform_delete: Env.boolean(ENV["S3_PERFORM_DELETE"]),
        service_name: service_name
      }
    end
  end
end

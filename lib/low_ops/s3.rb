require "aws-sdk-s3"
require "logger"
require "stringio"

module LowOps
  module S3
    module_function

    LOGGER = Logger.new($stdout).tap do |logger|
      logger.formatter = proc { |_severity, _time, _prog, msg| "[WARNING] lowops.s3: #{msg}\n" }
    end
    INFO_LOGGER = Logger.new($stdout).tap do |logger|
      logger.formatter = proc { |_severity, _time, _prog, msg| "[INFO] lowops.s3: #{msg}\n" }
    end

    AvatarPayload = Struct.new(:body, :content_type, :content_length, keyword_init: true)

    def available?
      @available == true
    end

    def config
      @config
    end

    def init!
      resolved = S3Config.resolve
      unless resolved
        service_name = Env.fetch("S3_SERVICE_NAME")
        if service_name.start_with?("com.mendix.storage.") && service_name != S3Config::MENDIX_S3_SERVICE
          LOGGER.warn("Storage service \"#{service_name}\" is not S3. Falling back to local file storage.")
        else
          LOGGER.warn(
            "S3 env vars incomplete (need S3_ACCESS_KEY_ID, S3_SECRET_ACCESS_KEY, " \
            "S3_BUCKET_NAME, S3_ENDPOINT; optional S3_SERVICE_NAME, S3_PERFORM_DELETE). " \
            "Falling back to local file storage."
          )
        end
        @available = false
        @client = nil
        @config = nil
        return false
      end

      if resolved[:bucket].empty?
        LOGGER.warn("S3_BUCKET_NAME is empty after parsing. Image uploads will use local storage.")
        @available = false
        @client = nil
        @config = nil
        return false
      end

      credentials = Aws::Credentials.new(resolved[:access_key_id], resolved[:secret_access_key])
      candidate = Aws::S3::Client.new(
        region: resolved[:region],
        endpoint: resolved[:endpoint],
        credentials: credentials,
        force_path_style: resolved[:force_path_style],
        request_checksum_calculation: "when_required",
        response_checksum_validation: "when_required"
      )

      begin
        verify_connection!(candidate, resolved)
        @client = candidate
        @config = resolved
        @available = true
        location = resolved[:prefix].empty? ? resolved[:bucket] : "#{resolved[:bucket]}/#{resolved[:prefix]}"
        INFO_LOGGER.info("S3 connection established (bucket: #{location}, region: #{resolved[:region]})")
        true
      rescue StandardError => e
        @available = false
        @client = nil
        @config = nil
        LOGGER.warn("S3 connection failed. Image uploads will use local storage. Reason: #{e.message}")
        false
      end
    end

    def build_object_key(relative_key)
      raise "S3 is not available" unless @config

      relative_key = relative_key.to_s.delete_prefix("/")
      return relative_key if @config[:prefix].empty?

      "#{@config[:prefix]}/#{relative_key}"
    end

    def upload_bytes(key, body, content_type)
      raise "S3 is not available" unless available?

      @client.put_object(
        bucket: @config[:bucket],
        key: key,
        body: body,
        content_type: content_type,
        content_length: body.bytesize
      )
      nil
    end

    def get_object(key)
      raise "S3 is not available" unless available?

      result = @client.get_object(bucket: @config[:bucket], key: key)
      body = result.body.read
      AvatarPayload.new(
        body: body,
        content_type: result.content_type.presence || "application/octet-stream",
        content_length: result.content_length || body.bytesize
      )
    end

    def delete_object(key)
      return if key.to_s.empty? || !available? || !@config[:perform_delete]

      @client.delete_object(bucket: @config[:bucket], key: key)
    rescue StandardError => e
      LOGGER.warn("Failed to delete S3 object \"#{key}\": #{e.message}")
    end

    def verify_connection!(client, settings)
      client.head_bucket(bucket: settings[:bucket])
    rescue StandardError => head_error
      params = { bucket: settings[:bucket], max_keys: 1 }
      params[:prefix] = "#{settings[:prefix]}/" unless settings[:prefix].empty?
      begin
        client.list_objects_v2(params)
      rescue StandardError
        raise head_error
      end
    end
  end
end

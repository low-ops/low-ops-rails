require "logger"
require "securerandom"
require "base64"

module Users
  class Avatars
    LOGGER = Logger.new($stdout).tap do |logger|
      logger.formatter = proc { |_severity, _time, _prog, msg| "[WARNING] lowops.avatars: #{msg}\n" }
    end

    DATA_URL = /\Adata:([^;]+);base64,(.+)\z/m
    ALLOWED = %w[.jpg .jpeg .png .gif .webp].freeze

    class << self
      def save(uploaded, user_id, previous_key)
        ext = extension(uploaded)
        content_type = uploaded[:content_type].presence || Marcel::MimeType.for(extension: ext) || "application/octet-stream"
        body = uploaded[:body]

        if LowOps::S3.available?
          relative_key = "avatars/#{user_id}/#{SecureRandom.hex(16)}#{ext}"
          key = LowOps::S3.build_object_key(relative_key)
          begin
            LowOps::S3.upload_bytes(key, body, content_type)
            if previous_key.present? && previous_key != key
              LowOps::S3.delete_object(previous_key)
            end
            return [ "/api/users/#{user_id}/avatar/", key ]
          rescue StandardError => e
            LOGGER.warn("S3 upload failed for user #{user_id}. Falling back to local storage. Reason: #{e.message}")
          end
        end

        avatars_dir = Rails.root.join("media", "avatars")
        FileUtils.mkdir_p(avatars_dir)
        filename = "#{SecureRandom.hex(16)}#{ext}"
        path = avatars_dir.join(filename)
        File.binwrite(path, body)
        [ "/media/avatars/#{filename}", nil ]
      end

      def load_payload(user)
        if user[:avatar_key].present? && LowOps::S3.available?
          begin
            return LowOps::S3.get_object(user[:avatar_key])
          rescue StandardError => e
            LOGGER.warn("Failed to load S3 avatar \"#{user[:avatar_key]}\": #{e.message}")
          end
        end

        avatar = user[:avatar].to_s
        if avatar.start_with?("/media/")
          relative = avatar.delete_prefix("/media/").delete_prefix("/")
          path = Rails.root.join("media", relative)
          if File.file?(path)
            body = File.binread(path)
            content_type = Marcel::MimeType.for(Pathname.new(path)) || "application/octet-stream"
            return LowOps::S3::AvatarPayload.new(
              body: body,
              content_type: content_type,
              content_length: body.bytesize
            )
          end
        end

        if avatar.start_with?("data:")
          match = avatar.match(DATA_URL)
          if match
            body = Base64.decode64(match[2])
            return LowOps::S3::AvatarPayload.new(
              body: body,
              content_type: match[1],
              content_length: body.bytesize
            )
          end
        end

        nil
      end

      def delete(avatar_key)
        LowOps::S3.delete_object(avatar_key) if avatar_key.present?
      end

      private

      def extension(uploaded)
        ext = File.extname(uploaded[:filename].to_s).downcase
        return ext if ALLOWED.include?(ext)

        guessed = Marcel::MimeType.for(uploaded[:body], name: uploaded[:filename], declared_type: uploaded[:content_type])
        ext = Rack::Mime::MIME_TYPES.invert[guessed].to_s
        ext = ".jpg" if ext == ".jpe"
        return ext if ALLOWED.include?(ext)

        ".jpg"
      end
    end
  end
end

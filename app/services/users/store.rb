require "logger"
require "thread"

module Users
  class Store
    LOGGER = Logger.new($stdout).tap do |logger|
      logger.formatter = proc { |_severity, _time, _prog, msg| "[INFO] lowops.users: #{msg}\n" }
    end
    WARN_LOGGER = Logger.new($stdout).tap do |logger|
      logger.formatter = proc { |_severity, _time, _prog, msg| "[WARNING] lowops.users: #{msg}\n" }
    end

    @mutex = Mutex.new
    @next_id = 4
    @memory_users = {
      1 => { id: 1, name: "Alice Johnson", email: "alice@example.com", avatar: nil, avatar_key: nil },
      2 => { id: 2, name: "Bob Smith", email: "bob@example.com", avatar: nil, avatar_key: nil },
      3 => { id: 3, name: "Carol Lee", email: "carol@example.com", avatar: nil, avatar_key: nil }
    }

    class << self
      def log_backend_mode
        if LowOps::Database.available?
          LOGGER.info("Users CRUD is using PostgreSQL")
        else
          WARN_LOGGER.warn("Users CRUD is using in-memory store")
        end

        if LowOps::S3.available?
          LOGGER.info("User images are using S3 storage")
        else
          WARN_LOGGER.warn("User images are using local storage")
        end
      end

      def list
        if LowOps::Database.available?
          return User.order(:id).map { |user| public_user(serialize_db(user)) }
        end

        @mutex.synchronize do
          @memory_users.keys.sort.map { |id| public_user(@memory_users[id]) }
        end
      end

      def get(user_id, include_private: false)
        user =
          if LowOps::Database.available?
            record = User.find_by(id: user_id)
            record ? serialize_db(record) : nil
          else
            @mutex.synchronize { deep_copy(@memory_users[user_id.to_i]) }
          end

        return nil unless user
        return user if include_private

        public_user(user).merge(avatar_key: user[:avatar_key])
      end

      def create(data)
        if LowOps::Database.available?
          record = User.create!(
            name: data[:name],
            email: data[:email],
            avatar: data[:avatar],
            avatar_key: data[:avatar_key]
          )
          if data[:pending_upload]
            avatar, key = Avatars.save(data[:pending_upload], record.id, nil)
            record.update!(avatar: avatar, avatar_key: key)
          end
          return public_user(serialize_db(record.reload))
        end

        @mutex.synchronize do
          id = @next_id
          @next_id += 1
          user = {
            id: id,
            name: data[:name],
            email: data[:email],
            avatar: data[:avatar],
            avatar_key: data[:avatar_key]
          }
          if data[:pending_upload]
            avatar, key = Avatars.save(data[:pending_upload], id, nil)
            user[:avatar] = avatar
            user[:avatar_key] = key
          end
          @memory_users[id] = user
          public_user(user)
        end
      end

      def update(user_id, data, partial:)
        if LowOps::Database.available?
          record = User.find_by(id: user_id)
          return nil unless record

          attrs = {}
          if partial
            attrs[:name] = data[:name] if data[:set_name]
            attrs[:email] = data[:email] if data[:set_email]
            if data[:set_avatar]
              attrs[:avatar] = data[:avatar]
              attrs[:avatar_key] = data[:avatar_key]
            end
          else
            attrs[:name] = data[:name]
            attrs[:email] = data[:email]
            if data[:set_avatar]
              attrs[:avatar] = data[:avatar]
              attrs[:avatar_key] = data[:avatar_key]
            end
          end
          record.update!(attrs) if attrs.any?
          return public_user(serialize_db(record.reload))
        end

        @mutex.synchronize do
          user = @memory_users[user_id.to_i]
          return nil unless user

          if partial
            user[:name] = data[:name] if data[:set_name]
            user[:email] = data[:email] if data[:set_email]
            if data[:set_avatar]
              user[:avatar] = data[:avatar]
              user[:avatar_key] = data[:avatar_key]
            end
          else
            user[:name] = data[:name]
            user[:email] = data[:email]
            if data[:set_avatar]
              user[:avatar] = data[:avatar]
              user[:avatar_key] = data[:avatar_key]
            end
          end
          public_user(user)
        end
      end

      def delete(user_id)
        if LowOps::Database.available?
          record = User.find_by(id: user_id)
          return false unless record

          Avatars.delete(record.avatar_key)
          record.destroy!
          return true
        end

        @mutex.synchronize do
          user = @memory_users.delete(user_id.to_i)
          return false unless user

          Avatars.delete(user[:avatar_key])
          true
        end
      end

      private

      def serialize_db(user)
        {
          id: user.id,
          name: user.name,
          email: user.email,
          avatar: user.avatar,
          avatar_key: user.avatar_key
        }
      end

      def public_user(user)
        avatar = user[:avatar]
        if user[:avatar_key].present?
          avatar = "/api/users/#{user[:id]}/avatar/"
        end
        {
          id: user[:id],
          name: user[:name],
          email: user[:email],
          avatar: avatar
        }
      end

      def deep_copy(user)
        return nil unless user

        user.transform_values { |value| value.is_a?(String) ? value.dup : value }
      end
    end
  end
end

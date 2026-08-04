require "logger"

module LowOps
  module Database
    module_function

    LOGGER = Logger.new($stdout).tap do |logger|
      logger.formatter = proc { |_severity, _time, _prog, msg| "[WARNING] lowops.database: #{msg}\n" }
    end
    INFO_LOGGER = Logger.new($stdout).tap do |logger|
      logger.formatter = proc { |_severity, _time, _prog, msg| "[INFO] lowops.database: #{msg}\n" }
    end

    def available?
      @available == true
    end

    def postgres_settings
      user = Env.fetch("POSTGRES_USER")
      password = Env.fetch("POSTGRES_PASSWORD")
      host = Env.fetch("POSTGRES_HOST")
      port = Env.fetch("POSTGRES_PORT")
      port = "5432" if port.empty?
      database = Env.fetch("POSTGRES_DATABASE")

      return nil if [ user, password, host, database ].any?(&:empty?)

      {
        user: user,
        password: password,
        host: host,
        port: port,
        database: database
      }
    end

    def init!
      settings = postgres_settings
      unless settings
        @available = false
        configure_sqlite!
        LOGGER.warn(
          "PostgreSQL env vars incomplete (need POSTGRES_HOST, POSTGRES_PORT, " \
          "POSTGRES_DATABASE, POSTGRES_USER, POSTGRES_PASSWORD). " \
          "Falling back to local in-memory users store."
        )
        return false
      end

      configure_postgres!(settings)

      begin
        ActiveRecord::Base.connection_pool.with_connection do |conn|
          conn.execute("SELECT 1")
          ensure_schema!(conn)
        end
        @available = true
        INFO_LOGGER.info(
          "Database connection established (#{settings[:host]}:#{settings[:port]}/#{settings[:database]})"
        )
        true
      rescue StandardError => e
        @available = false
        configure_sqlite!
        LOGGER.warn("Database connection failed. Falling back to in-memory users store. Reason: #{e.message}")
        false
      end
    end

    def configure_postgres!(settings)
      ActiveRecord::Base.establish_connection(
        adapter: "postgresql",
        host: settings[:host],
        port: settings[:port],
        database: settings[:database],
        username: settings[:user],
        password: settings[:password],
        pool: ENV.fetch("RAILS_MAX_THREADS", 5).to_i,
        connect_timeout: 5
      )
    end

    def configure_sqlite!
      ActiveRecord::Base.establish_connection(
        adapter: "sqlite3",
        database: Rails.root.join("storage", "#{Rails.env}.sqlite3").to_s,
        pool: ENV.fetch("RAILS_MAX_THREADS", 5).to_i,
        timeout: 5000
      )
    end

    def ensure_schema!(conn)
      conn.execute(<<~SQL)
        CREATE TABLE IF NOT EXISTS users (
          id BIGSERIAL PRIMARY KEY,
          name VARCHAR(150) NOT NULL,
          email VARCHAR(254) NOT NULL UNIQUE,
          avatar TEXT,
          avatar_key VARCHAR(500),
          created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
          updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
        )
      SQL
    end
  end
end

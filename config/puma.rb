threads_count = ENV.fetch("RAILS_MAX_THREADS", 3)
threads threads_count, threads_count

port ENV.fetch("PORT", 8000)
environment ENV.fetch("RAILS_ENV", "development")
worker_shutdown_timeout ENV.fetch("WORKER_SHUTDOWN_TIMEOUT", 30).to_i

plugin :tmp_restart
pidfile ENV["PIDFILE"] if ENV["PIDFILE"]

class NoCacheMiddleware
  STATIC_PREFIXES = %w[/assets/ /media/].freeze

  def initialize(app)
    @app = app
  end

  def call(env)
    status, headers, body = @app.call(env)
    return [ status, headers, body ] if headers["Cache-Control"].present?

    path = env["PATH_INFO"].to_s
    return [ status, headers, body ] if STATIC_PREFIXES.any? { |prefix| path.start_with?(prefix) }

    content_type = headers["Content-Type"].to_s
    if content_type.include?("text/html") || content_type.include?("application/json")
      headers = headers.merge(
        "Cache-Control" => "no-store, no-cache, must-revalidate",
        "Pragma" => "no-cache"
      )
    end

    [ status, headers, body ]
  end
end

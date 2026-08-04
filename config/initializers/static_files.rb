class PrefixStatic
  def initialize(app, url_prefix:, root:)
    @app = app
    @url_prefix = url_prefix.chomp("/")
    @files = Rack::Files.new(root.to_s)
  end

  def call(env)
    path = env["PATH_INFO"].to_s
    if path == @url_prefix || path.start_with?("#{@url_prefix}/")
      relative = path.delete_prefix(@url_prefix)
      relative = "/" if relative.empty?
      return @files.call(env.merge("PATH_INFO" => relative))
    end

    @app.call(env)
  end
end

Rails.application.config.middleware.insert_before(
  ActionDispatch::Static,
  PrefixStatic,
  url_prefix: "/static",
  root: Rails.root.join("assets")
)

Rails.application.config.middleware.insert_before(
  ActionDispatch::Static,
  PrefixStatic,
  url_prefix: "/media",
  root: Rails.root.join("media")
)

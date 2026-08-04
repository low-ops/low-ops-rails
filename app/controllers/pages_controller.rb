class PagesController < ApplicationController
  def home
    render html: home_html.html_safe, layout: false
  end

  def detail
    render html: detail_html(params[:user_id]).html_safe, layout: false
  end

  private

  def home_html
    File.read(Rails.root.join("templates", "home.html"))
  end

  def detail_html(user_id)
    File.read(Rails.root.join("templates", "detail.html")).gsub("{{.UserID}}", ERB::Util.html_escape(user_id.to_s))
  end
end

class OpenapiController < ApplicationController
  def show
    send_file Rails.root.join("openapi.yaml"), type: "application/yaml", disposition: "inline"
  end
end

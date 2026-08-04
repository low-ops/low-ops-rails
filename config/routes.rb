Rails.application.routes.draw do
  get "health", to: "health#show"
  get "healthz", to: "health#show"
  get "ready", to: "health#show"
  get "up", to: "health#show"
  get "openapi.yaml", to: "openapi#show"

  root "pages#home"
  get "users/:user_id", to: "pages#detail", as: :user_page
  get "users/:user_id/", to: "pages#detail"

  scope path: "api/users" do
    get "/", to: "api/users#index"
    post "/", to: "api/users#create"
    get "", to: "api/users#index"
    post "", to: "api/users#create"

    get ":user_id/avatar", to: "api/users#avatar"
    get ":user_id/avatar/", to: "api/users#avatar"

    get ":user_id", to: "api/users#show"
    get ":user_id/", to: "api/users#show"
    put ":user_id", to: "api/users#update"
    put ":user_id/", to: "api/users#update"
    patch ":user_id", to: "api/users#update"
    patch ":user_id/", to: "api/users#update"
    delete ":user_id", to: "api/users#destroy"
    delete ":user_id/", to: "api/users#destroy"
  end
end

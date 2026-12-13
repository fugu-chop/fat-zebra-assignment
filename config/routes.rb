Rails.application.routes.draw do
  # Health check for Docker and load balancers.
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api, defaults: { format: :json } do
    namespace :v1 do
      resource :session, only: %i[create show destroy]
      resources :users, only: %i[index create update]
    end
  end
end

Rails.application.routes.draw do
  namespace :api, defaults: { format: :json } do
    namespace :v1 do
      resources :reflection_cards, only: :index
    end
  end

  resources :stories do
    resources :votes, only: :create
    resources :comments, only: %i[ create destroy ] do
      resource :usefulness, only: %i[ create destroy ]
    end
    resource :bookmark, only: %i[ create destroy ]
  end
  resources :companies do
    get :similar, on: :collection
    resources :reviews, only: %i[ create edit update destroy ] do
      resource :reply, only: %i[ new create edit update destroy ], controller: "review_replies"
    end
    resources :company_representatives, only: %i[ new create ], path: "representatives"
  end
  resources :company_representatives, only: %i[ show update ]
  resources :subscriptions, only: :create
  resources :tags
  resources :articles do
    resource :usefulness, only: %i[ create destroy ]
  end
  devise_for :users, skip: :registrations
  devise_scope :user do
    get "/users/edit", to: "devise/registrations#edit", as: :edit_user_registration
    patch "/users", to: "devise/registrations#update", as: :user_registration
    put "/users", to: "devise/registrations#update"
    delete "/users", to: "devise/registrations#destroy"
  end
  resources :invites, only: %i[ index create destroy ]
  get "/accept-invite", to: "invite_acceptances#show", as: :accept_invite
  post "/accept-invite", to: "invite_acceptances#create"
  namespace :admin do
    resource :invitation_permission, only: :update, controller: "invitation_permissions"
    resource :editorial_analytics, only: :show, controller: "editorial_analytics"
    resources :stories, only: :index
    resources :subscriptions, only: :index
  end
  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
  root "home#index"
  get "about", to: "pages#about"
  match "/404", to: "errors#not_found", via: :all
  get "rules", to: "pages#rules"
  get "privacy", to: "pages#privacy"
  resource :profile, only: %i[ show edit update ]
  get "profile/merch", to: "merch#index", as: :profile_merch
  get "profile/merch/agenda", to: "merch#agenda", as: :profile_merch_agenda
  get "profile/merch/paperclips", to: "merch#paperclips", as: :profile_merch_paperclips
  resources :public_profiles, path: "people", only: :show
end

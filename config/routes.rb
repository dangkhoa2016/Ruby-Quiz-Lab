require "sidekiq/web"

Rails.application.routes.draw do
  authenticate :user, lambda { |user| user.admin? } do
    mount Sidekiq::Web => "/admin/sidekiq"
  end

  devise_for :users, skip: [:registrations], path: "admin/auth", controllers: { sessions: "admin/sessions" }
  devise_for :students, class_name: "User", path: "user/auth", controllers: {
    sessions: "user/sessions",
    registrations: "user/registrations"
  }
  
  namespace :admin do
    root "dashboard#index"

    resources :topics do
      collection do
        get :options
      end
    end
    resources :questions do
      collection do
        get  :import
        post :import
      end
      member do
        patch :update_status
      end
    end
    resources :users, only: [:index, :show]
    resources :reports,  only: [:index] do
      collection do
        get :export
      end
    end
  end

  namespace :user do
    root "dashboard#index"
    resources :quizzes, only: [:new, :create, :show] do
      member do
        post :submit
        get  :result
      end
    end
    resource :history, only: [:show]
  end

  root "home#index"
  get "up" => "rails/health#show", as: :rails_health_check
end

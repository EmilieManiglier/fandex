# frozen_string_literal: true

# rubocop:disable Metrics/BlockLength
Rails.application.routes.draw do
  devise_for :admin_users, ActiveAdmin::Devise.config
  ActiveAdmin.routes(self)
  Healthcheck.routes(self)

  mount LetterOpenerWeb::Engine, at: '/letter_opener' if Rails.env.development?

  if Rails.env.local?
    mount Rswag::Ui::Engine => '/api/documentation'
    mount Rswag::Api::Engine => '/api/documentation'
  end

  devise_scope :user do
    scope '/api/v1/users', defaults: { format: :json } do
      post   '/sign_in',       to: 'api/v1/users/sessions#create'
      delete '/sign_out',      to: 'api/v1/users/sessions#destroy'
      post   '/sign_up',       to: 'api/v1/users/registrations#create'
      get    '/check_username', to: 'api/v1/users/registrations#check_username'
      get    '/me', to: 'api/v1/users/sessions#show'
      put    '/profile',       to: 'api/v1/users/registrations#update'
      patch  '/profile',       to: 'api/v1/users/registrations#update'
      delete '',               to: 'api/v1/users/registrations#destroy'
      put    '/password',      to: 'api/v1/users/passwords#update'
      post   '/password',      to: 'api/v1/users/passwords#create'
      post   '/confirmation',  to: 'api/v1/users/confirmations#create'
      put    '/confirmation',  to: 'api/v1/users/confirmations#update'
      delete '/confirmation',  to: 'api/v1/users/confirmations#destroy'
      put    '/invitations',   to: 'api/v1/users/invitations#update'
    end
  end
  devise_for :users, skip: :all

  namespace :api, defaults: { format: :json } do
    namespace :v1 do
      resources :csrf_tokens, only: :index
      resources :contact_messages, only: :create
      post 'tmdb_sync', to: 'tmdb_syncs#create'
      resources :external_works, only: [:index]

      resources :franchises, only: [:index, :show, :create, :update, :destroy] do
        member do
          post 'works', to: 'franchises#add_works'
          delete 'works/:work_slug', to: 'franchises#remove_work'
          post 'merge'
        end
      end
      resources :genres, only: [:index]
      resources :people, only: [:show]
      resources :works, only: [:index, :show, :create, :update, :destroy] do
        get :stats, on: :collection
        get :facets, on: :collection
        get :languages, on: :collection
        get :keywords, on: :collection
        # No format suffix: only /works/suggestions reaches the action (it is rate limited, see rack_attack.rb)
        get :suggestions, on: :collection, format: false
        resource :rating, only: [:create, :update, :destroy], controller: :work_ratings
        resource :progress, only: [:update, :destroy], controller: :work_progresses do
          post :complete_seasons
        end
        resource :watch_date, only: [:update, :destroy], controller: :work_watch_dates
        resource :release_alert, only: [:update, :destroy], controller: :release_alerts
        resource :watch_count, only: :update, controller: :work_watch_counts
        resources :comments, only: [:index, :create, :update, :destroy] do
          resource :report, only: :create, controller: :comment_reports
        end
      end
      resource :watch_stats, only: :show
      resources :notifications, only: [:index, :update] do
        post :read_all, on: :collection
      end
      resource :data_export, only: :show
      resources :seasons, only: [:index, :show]
      resources :sessions, only: [:index]
      resources :terms, only: [:index]
      resources :user_terms, only: [:create]

      resources :lists, param: :slug, only: [:index, :show, :create, :update, :destroy] do
        member do
          post 'works', to: 'lists#add_work'
          delete 'works/:work_slug', to: 'lists#remove_work'
          post 'works/:work_slug/move', to: 'lists#move_work'
          post 'works/:work_slug/copy', to: 'lists#copy_work'
        end
      end

      if App::RunIn::DEVELOPMENT || App::RunIn::TEST || App::RunIn::JENKINS
        namespace :test do
          post 'factories', to: 'factories#create'
          delete 'database', to: 'database#destroy'
        end
      end
    end
  end
end
# rubocop:enable Metrics/BlockLength

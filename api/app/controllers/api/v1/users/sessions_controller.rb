# frozen_string_literal: true

module Api
  module V1
    module Users
      # SessionsController
      class SessionsController < Devise::SessionsController
        include ApiConcern
        include RendersPrivateUser

        def show
          return render401 unless current_user

          render json: UserSerializer.render(current_user, view: :private), status: :ok
        end

        def destroy
          super do |_resource|
            # NOTE: Using the wildcard "*" for Clear-Site-Data in Chrome can introduce noticeable
            # latency (request stays pending while the browser clears caches, execution contexts, etc.).
            # Firefox currently implements less of this spec so it returns instantly.
            # We scope the header to only what we really need: cookies + storage.
            # If you need to also clear cache, add "cache". Avoid "executionContexts" unless mandatory.
            # https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Clear-Site-Data#:~:text=The%20HTTP%20Clear%2DSite%2DData,by%20browsers%20for%20their%20origins.
            response.headers['Clear-Site-Data'] = '"cookies","storage"'
          end
        end
      end
    end
  end
end

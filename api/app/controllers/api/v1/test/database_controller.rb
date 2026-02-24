# frozen_string_literal: true

module Api
  module V1
    module Test
      # Controller to allow Cypress tests to clear the database
      class DatabaseController < Api::V1::ApiController
        skip_before_action :authenticate_user!, only: :destroy
        skip_before_action :verify_authenticity_token, only: :destroy

        before_action lambda {
          head :not_found unless App::RunIn::DEVELOPMENT || App::RunIn::TEST || App::RunIn::JENKINS
        }

        def destroy
          connection = ActiveRecord::Base.connection
          tables = connection.tables.sort - ['ar_internal_metadata', 'schema_migrations']

          tables.each do |table|
            connection.execute(%(TRUNCATE "#{table}" RESTART IDENTITY CASCADE;))
          end

          render json: { truncated: true }
        end
      end
    end
  end
end

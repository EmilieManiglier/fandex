# frozen_string_literal: true

module Api
  module V1
    module Test
      # Controller to allow Cypress tests to create factories
      class FactoriesController < Api::V1::ApiController
        skip_before_action :authenticate_user!, only: :create
        skip_before_action :verify_authenticity_token, only: :create

        before_action lambda {
          head :not_found unless App::RunIn::DEVELOPMENT || App::RunIn::TEST || App::RunIn::JENKINS
        }

        def create
          args = factory_params
          record = FactoryBot.create(
            args[:name].to_sym,
            *Array(args[:traits]).map(&:to_sym),
            (args[:attributes].presence || {}).to_h
          )

          render json: record, status: :created
        rescue StandardError => e
          render json: { error: e.message, factory: args }, status: :unprocessable_content
        end

        private

        def factory_params
          params.expect(factory: [:name, { traits: [], attributes: {} }])
        end
      end
    end
  end
end

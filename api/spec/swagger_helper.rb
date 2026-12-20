# frozen_string_literal: true

require 'rails_helper'
require 'json/schema_builder'

# this block ensures if any schema element is extra or missing, the test fails.
JSON::SchemaBuilder.configure do |opts|
  opts.validate_schema = true
  opts.strict = true
end

# let spec know where the schemas are!
Dir['./spec/schemas/*.rb'].each { |file| require file }

RSpec.configure do |config|
  config.rswag_dry_run = true

  # Specify a root folder where Swagger JSON files are generated
  # NOTE: If you're using the rswag-api to serve API descriptions, you'll need
  # to ensure that it's configured to serve Swagger from the same folder
  config.openapi_root = Rails.root.join('swagger').to_s

  # Define one or more Swagger documents and provide global metadata for each one
  # When you run the 'rswag:specs:swaggerize' rake task, the complete Swagger will
  # be generated at the provided relative path under swagger_root
  # By default, the operations defined in spec files are added to the first
  # document below. You can override this behavior by adding a swagger_doc tag to the
  # the root example_group in your specs, e.g. describe '...', swagger_doc: 'v2/swagger.json'
  config.openapi_specs = {
    'v1/swagger.yaml' => {
      openapi: '3.0.1',
      info: {
        title: 'API V1',
        version: 'v1'
      },
      consumes: ['application/json'],
      produces: ['application/json'],
      components: {
        schemas: {
          user: {
            type: :object,
            properties: {
              firstname: { type: :string },
              lastname: { type: :string },
              email: { type: :string }
            },
            required: ['email']
          },
          invitation: {
            type: :object,
            properties: {
              email: { type: :string }
            },
            required: ['email']
          },
          hidden_content: {
            type: :object,
            description: 'Hidden language groups (en, fr, ko, ja, other) by work type',
            properties: ['movie', 'serie', 'anime', 'manga', 'manhwa'].index_with do
              { type: :array, items: { type: :string, enum: ['en', 'fr', 'ko', 'ja', 'other'] } }
            end
          },
          update_user: {
            type: :object,
            properties: {}
          },
          accept_invitation: {
            type: :object,
            properties: {
              firstname: { type: :string },
              lastname: { type: :string },
              invitation_token: { type: :string },
              password: { type: :string },
              password_confirmation: { type: :string },
              terms_accepted: { type: :boolean, description: 'Required while terms are in effect' }
            },
            required: ['firstname', 'lastname', 'invitation_token', 'password', 'password_confirmation']
          },
          term: {
            type: :object,
            properties: {
              version: { type: :integer },
              effective_at: { type: :string, format: :datetime },
              document_url: { type: :string },
              has_accepted_last_version: { type: :boolean }
            }
          }
        },
        securitySchemes: {
          cookie_auth: {
            type: :apiKey,
            name: "_#{ENV.fetch('APP_SESSION_KEY', '')}_session",
            in: :cookie
          }
        }
      },
      security: [{ cookie_auth: [] }],
      paths: {},
      servers: [
        {
          url: 'http://{defaultHost}',
          variables: {
            defaultHost: {
              default: 'localhost:5200'
            }
          }
        }
      ]
    }
  }

  # Specify the format of the output Swagger file when running 'rswag:specs:swaggerize'.
  # The swagger_docs configuration option has the filename including format in
  # the key, this may want to be changed to avoid putting yaml in json files.
  # Defaults to json. Accepts ':json' and ':yaml'.
  config.openapi_format = :yaml
end

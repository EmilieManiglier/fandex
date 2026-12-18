# frozen_string_literal: true

# Devise failure app that adds the reason of the failure to the JSON body (e.g. `unconfirmed`),
# so that the front app can tell an unconfirmed account from wrong credentials
class JsonFailureApp < Devise::FailureApp
  def http_auth_body
    return super unless request_format == :json

    { error: i18n_message, reason: warden_message }.to_json
  end
end

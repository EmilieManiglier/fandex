# frozen_string_literal: true

# Helper method to use in request specs
module RequestHelpers
  def json_response(**options)
    @json_response ||= JSON.parse(response.body, options)
  end

  def add_header(key, value)
    custom_headers.merge!({ key => value })
  end

  def custom_headers
    @custom_headers ||= {}
  end

  def authenticity_token
    if @token.blank?
      get '/api/v1/csrf_tokens'
      @token = response.cookies['_fandex_csrf_token']
    end

    @token
  end

  # This method is needed to have working spec + working swagger ui try block
  def remove_empty_csrf_token_from_headers(headers)
    return headers if headers[:'X-CSRF-Token'].blank?

    headers.tap { |hs| hs.delete(:'X-CSRF-Token') } if headers.present? && headers[:'X-CSRF-Token'] == 'fake-token'
  end

  [:get, :post, :patch, :put, :delete].each do |verb|
    define_method(verb) do |path, args = {}|
      args[:headers] = remove_empty_csrf_token_from_headers(args[:headers]) if args[:headers].present?

      add_header('X-CSRF-Token', authenticity_token) unless verb == :get

      default_args = { headers: custom_headers }
      # Added because of swagger : params was string
      default_args[:as] = :json unless args.key?(:params) && args[:params].is_a?(String)

      super(path, **default_args.deep_merge(args))
    end
  end
end

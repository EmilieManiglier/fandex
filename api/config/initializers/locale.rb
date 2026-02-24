# frozen_string_literal: true

# Where the I18n library should search for translation files
I18n.load_path += Rails.root.glob('config/locales/**/*.{rb,yml}')

# Permitted locales available for the application
I18n.available_locales = [:fr]

# Set default locale to something other than :en
I18n.default_locale = :fr

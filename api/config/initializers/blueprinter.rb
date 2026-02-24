# frozen_string_literal: true

Blueprinter.configure do |config|
  config.field_default = ''
  config.association_default = {}
  config.datetime_format = ->(datetime) { datetime.nil? ? datetime : datetime.iso8601 }
end

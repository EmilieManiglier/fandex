# frozen_string_literal: true

# Concern to translate i18n with format enum.attributes.value
module EnumTranslatable
  extend ActiveSupport::Concern

  included do
    def i18n_enum(attribute, value = nil)
      value ||= public_send(attribute)
      self.class.i18n_message(attribute.to_s.pluralize, value)
    end

    def self.i18n_enum_collection(attribute)
      pluralized_attributes = attribute.to_s.pluralize
      public_send(pluralized_attributes).map do |key, value|
        [i18n_message(pluralized_attributes, key), value]
      end
    end

    def self.i18n_message(attribute, key)
      I18n.t("activerecord.attributes.#{model_name.i18n_key}.#{attribute}.#{key}")
    end
  end
end

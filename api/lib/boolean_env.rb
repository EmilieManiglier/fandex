# frozen_string_literal: true

# Helper model to translate ENV variables into booleans
# Is false if the ENV does not exist
class BooleanEnv
  TRUTHY_VALUES = ['true'].freeze
  FALSEY_VALUES = ['false'].freeze

  attr_reader :value

  def initialize(env_variable_name)
    @value = ENV[env_variable_name].to_s.downcase
    to_boolean?
  end

  def self.true?(env_variable_name)
    new(env_variable_name).to_boolean?
  end

  def to_boolean?
    TRUTHY_VALUES.include?(value.to_s)
  end
end

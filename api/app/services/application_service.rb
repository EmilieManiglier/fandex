# frozen_string_literal: true

# Main ApplicationService
class ApplicationService
  def self.inherited(subclass)
    subclass.prepend DoWithLogging
    super
  end

  def self.call(...)
    new(...).call
  end
end

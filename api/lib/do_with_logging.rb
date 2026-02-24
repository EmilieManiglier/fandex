# frozen_string_literal: true

# This allows to log the start and end of all jobs / services automatically
module DoWithLogging
  def perform(*, **)
    Rails.logger.info { "Started #{self.class.name}" }
    result = super
    Rails.logger.info { "Finished #{self.class.name}" }

    result
  end

  def call(*, **)
    Rails.logger.info { "Started #{self.class.name}" }
    result = super
    Rails.logger.info { "Finished #{self.class.name}" }

    result
  end
end

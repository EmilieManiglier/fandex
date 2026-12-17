# frozen_string_literal: true

# Main ActiveRecord model
class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true

  def self.ransackable_associations(_auth_object = nil)
    []
  end
end

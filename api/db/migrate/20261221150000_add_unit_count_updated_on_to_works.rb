# frozen_string_literal: true

# Date on which the number of episodes or chapters of a work was last checked, given by an admin:
# the count of an ongoing work changes over time
class AddUnitCountUpdatedOnToWorks < ActiveRecord::Migration[8.1]
  def change
    add_column :works, :unit_count_updated_on, :date
  end
end

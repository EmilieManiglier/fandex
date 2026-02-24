# frozen_string_literal: true

# This block will automatically empty the database every time db:seed is run.
ActiveRecord::Base.connection.tables.each do |table|
  UserTerm.destroy_all
  Term.destroy_all
  User.destroy_all
  AdminUser.destroy_all

  # http://stackoverflow.com/questions/2097052/rails-way-to-reset-seed-on-id-field
  ActiveRecord::Base.connection.reset_pk_sequence! table
end

load Rails.root.join('db/seeds/users.rb')
load Rails.root.join('db/seeds/terms.rb')
load Rails.root.join('db/seeds/admin_users.rb')

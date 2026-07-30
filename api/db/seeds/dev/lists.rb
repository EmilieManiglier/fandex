# frozen_string_literal: true

# Create default favorite list for every users
User.find_each do |user|
  user.lists.find_or_create_by!(slug: 'favorites') do |list|
    list.name = 'Favoris'
    list.is_public = false
    list.is_auto_list = true
  end
end

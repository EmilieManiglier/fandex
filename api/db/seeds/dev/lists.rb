# frozen_string_literal: true

# Create default lists (favorites, to watch, watched) for every user
User.find_each do |user|
  List::DEFAULT_LISTS.each do |slug, name|
    user.lists.find_or_create_by!(slug: slug) do |list|
      list.name = name
      list.is_public = false
      list.is_auto_list = true
    end
  end
end

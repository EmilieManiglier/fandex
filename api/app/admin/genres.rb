# frozen_string_literal: true

ActiveAdmin.register Genre do
  menu priority: 3

  permit_params :name, :slug

  filter :name
  filter :slug

  index do
    selectable_column
    id_column
    column :name
    column :slug
    actions
  end

  form do |f|
    f.inputs do
      f.input :name
      f.input :slug
    end
    f.actions
  end
end

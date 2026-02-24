# frozen_string_literal: true

ActiveAdmin.register Term do
  menu priority: 7

  permit_params :content,
                :effective_at,
                :version

  filter :effective_at
  filter :version

  index do
    selectable_column
    id_column
    column :version
    column :effective_at
    column(:users_count) { |t| t.user_terms.count }
    column :created_at
    actions
  end

  show do
    attributes_table do
      row :version
      row :effective_at
      row(:users_count) { |t| t.user_terms.count }
      row :created_at
      row(:content) { |t| t.content.to_s }
    end
  end

  form do |f|
    f.inputs do
      f.input :version
      f.input :effective_at, as: :date_picker
      f.input :content, as: :rich_text_area
    end

    f.actions
  end
end

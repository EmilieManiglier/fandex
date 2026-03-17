# frozen_string_literal: true

ActiveAdmin.register User do
  menu priority: 2

  before_action :remove_params_if_blank, only: [:create, :update]

  permit_params :email,
                :password,
                :password_confirmation,
                :username

  filter :email
  filter :username
  filter :current_sign_in_at
  filter :created_at

  controller do
    def remove_params_if_blank
      # Remove password if blank
      return unless params[:user][:password].blank? && params[:user][:password_confirmation].blank?

      params[:user].delete(:password)
      params[:user].delete(:password_confirmation)
    end
  end

  index do
    selectable_column
    id_column
    column :username
    column :email
    column(:status) { |u| status_tag u.status }
    column :current_sign_in_at
    column :sign_in_count
    column :created_at
    actions
  end

  show do
    attributes_table do
      row :username
      row :email
      row :created_at
      row :updated_at
    end

    panel I18n.t('active_admin.user.show.panel_terms.title') do
      table_for user.terms.order(created_at: :desc) do
        column(:version)
        column(:effective_at)
      end
    end
  end

  form do |f|
    f.inputs do
      f.input :username
      f.input :email
      if f.object.new_record?
        f.input :password
        f.input :password_confirmation
      end
    end
    f.actions
  end
end

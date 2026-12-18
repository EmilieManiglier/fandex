# frozen_string_literal: true

ActiveAdmin.register User do
  before_action :remove_params_if_blank, only: [:create, :update]

  permit_params :email,
                :password,
                :password_confirmation,
                :username,
                :firstname,
                :lastname,
                :admin

  filter :email
  filter :username
  filter :current_sign_in_at
  filter :created_at

  controller do
    # Admins fix the email right away, without waiting for the user to confirm it. A pending email change
    # is dropped, otherwise its code would later replace the email fixed by the admin
    def save_resource(object)
      if object.persisted? && object.will_save_change_to_email?
        object.skip_reconfirmation!
        object.unconfirmed_email = nil
        object.confirmation_code_digest = nil
      end

      super
    end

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
    column :firstname
    column :lastname
    column :email
    column :admin
    column(:status) { |u| status_tag u.status }
    column :current_sign_in_at
    column :sign_in_count
    column :created_at
    actions
  end

  show do
    attributes_table do
      row :username
      row :firstname
      row :lastname
      row :email
      row :admin
      row :created_at
      row :updated_at
    end
  end

  form do |f|
    f.inputs do
      f.input :username
      f.input :firstname
      f.input :lastname
      f.input :email
      f.input :admin
      if f.object.new_record?
        f.input :password
        f.input :password_confirmation
      end
    end
    f.actions
  end
end

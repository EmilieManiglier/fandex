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
  filter :suspended_at

  scope :all, default: true
  scope 'Actifs', :not_suspended
  scope 'Suspendus', :suspended

  # The admin may write a comment in a modal: it is sent to the user in the email telling them about the action.
  # Each account is processed on its own: a failure is reported without stopping the others
  batch_action :destroy,
               partial: 'active_admin/users/batch_destroy_modal',
               link_html_options: { 'data-modal-target': 'batch-destroy-users-modal',
                                    'data-modal-show': 'batch-destroy-users-modal' } do |ids, inputs|
    batch_process_users(ids, :batch_destroyed, preload: [:lists, :work_ratings]) do |user|
      user.delete_account!(comment: inputs['comment'])
    end
  end

  batch_action :suspend,
               partial: 'active_admin/users/batch_suspend_modal',
               link_html_options: { 'data-modal-target': 'batch-suspend-users-modal',
                                    'data-modal-show': 'batch-suspend-users-modal' } do |ids, inputs|
    batch_process_users(ids, :batch_suspended) { it.suspend!(comment: inputs['comment']) }
  end

  batch_action :reactivate, confirm: proc { I18n.t('active_admin.users.batch_reactivate_confirmation') } do |ids|
    batch_process_users(ids, :batch_reactivated, &:reactivate!)
  end

  # The user can no longer sign in, and is signed out on their next request
  member_action :suspend, method: :put do
    resource.suspend!(comment: params[:comment])
    redirect_to resource_path, notice: I18n.t('active_admin.users.suspended')
  end

  member_action :reactivate, method: :put do
    resource.reactivate!
    redirect_to resource_path, notice: I18n.t('active_admin.users.reactivated')
  end

  # Replaced by a button opening the modal asking for a comment
  config.remove_action_item(:destroy)

  action_item :suspend, only: :show, if: proc { !resource.suspended? } do
    button_tag I18n.t('active_admin.users.suspend'),
               type: 'button',
               class: 'action-item-button',
               data: { modal_target: 'suspend-user-modal', modal_show: 'suspend-user-modal' }
  end

  action_item :reactivate, only: :show, if: proc { resource.suspended? } do
    link_to I18n.t('active_admin.users.reactivate'), reactivate_admin_user_path(resource),
            method: :put,
            class: 'action-item-button',
            data: { confirm: I18n.t('active_admin.users.reactivate_confirmation', username: resource.username) }
  end

  action_item :destroy_account, only: :show do
    button_tag I18n.t('active_admin.users.destroy'),
               type: 'button',
               class: 'action-item-button',
               data: { modal_target: 'destroy-user-modal', modal_show: 'destroy-user-modal' }
  end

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

    # Deleted from the modal of the show page, with the comment sent to the user
    def destroy_resource(object)
      object.delete_account!(comment: params[:comment])
    end

    # Redirects with the accounts which could not be processed, if any
    def batch_process_users(ids, notice, preload: [])
      failed = batch_action_collection.preload(preload).find(ids).reject do |user|
        yield user
        true
      rescue ActiveRecord::ActiveRecordError => e
        Rails.logger.error("Batch action on user #{user.id} failed: #{e.message}")
        false
      end

      failure = I18n.t('active_admin.users.batch_failed', usernames: failed.map(&:username).join(', '))
      redirect_to collection_path, notice: I18n.t("active_admin.users.#{notice}"), alert: (failure if failed.any?)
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
    # Deletion goes through the show page or the batch action, which ask for a comment sent to the user
    actions defaults: false do |user|
      item I18n.t('active_admin.view'), resource_path(user)
      item I18n.t('active_admin.edit'), edit_resource_path(user)
    end
  end

  show do
    attributes_table do
      row :username
      row :firstname
      row :lastname
      row :email
      row :admin
      row(:status) { |u| status_tag u.status }
      row :suspended_at
      row :created_at
      row :updated_at
    end

    unless resource.suspended?
      render 'active_admin/shared/comment_modal',
             id: 'suspend-user-modal',
             title: I18n.t('active_admin.users.suspend_one.title', username: resource.username),
             text: I18n.t('active_admin.users.suspend_one.text'),
             submit_label: I18n.t('active_admin.users.suspend'),
             url: suspend_admin_user_path(resource),
             method: :put
    end
    render 'active_admin/shared/comment_modal',
           id: 'destroy-user-modal',
           title: I18n.t('active_admin.users.destroy_one.title', username: resource.username),
           text: I18n.t('active_admin.users.destroy_one.text'),
           submit_label: I18n.t('active_admin.users.destroy'),
           url: admin_user_path(resource),
           method: :delete,
           danger: true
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

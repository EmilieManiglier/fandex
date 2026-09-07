# frozen_string_literal: true

ActiveAdmin.register WorkDuplicate do
  menu label: 'Doublons', priority: 4

  permit_params :status, :reason

  filter :status
  filter :reason

  scope :all, default: true
  scope :pending
  scope :resolved
  scope :dismissed

  index do
    selectable_column
    id_column
    column 'Œuvre A' do |duplicate|
      link_to duplicate.work.title, admin_work_path(duplicate.work)
    end
    column 'Œuvre B' do |duplicate|
      link_to duplicate.duplicate_work.title, admin_work_path(duplicate.duplicate_work)
    end
    column :reason
    column :status do |duplicate|
      status_tag duplicate.status
    end
    column :created_at
    actions defaults: true do |duplicate|
      if duplicate.pending?
        item 'Marquer résolu', resolve_admin_work_duplicate_path(duplicate), method: :put
        item 'Ignorer', dismiss_admin_work_duplicate_path(duplicate), method: :put
      end
    end
  end

  show do
    attributes_table do
      row :id
      row :work do |duplicate|
        link_to duplicate.work.title, admin_work_path(duplicate.work)
      end
      row :duplicate_work do |duplicate|
        link_to duplicate.duplicate_work.title, admin_work_path(duplicate.duplicate_work)
      end
      row :reason
      row :status do |duplicate|
        status_tag duplicate.status
      end
      row :created_at
      row :updated_at
    end
  end

  member_action :resolve, method: :put do
    resource.update!(status: :resolved)
    redirect_to admin_work_duplicates_path, notice: 'Doublon marqué comme résolu.'
  end

  member_action :dismiss, method: :put do
    resource.update!(status: :dismissed)
    redirect_to admin_work_duplicates_path, notice: 'Doublon ignoré.'
  end
end

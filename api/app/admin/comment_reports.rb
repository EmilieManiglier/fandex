# frozen_string_literal: true

ActiveAdmin.register CommentReport do
  menu label: 'Signalements', priority: 6

  actions :index, :show

  filter :reason, as: :select, collection: -> { CommentReport.reasons.keys }
  filter :status, as: :select, collection: -> { CommentReport.statuses.keys }
  filter :created_at

  scope :all
  scope :pending, default: true
  scope :resolved
  scope :dismissed

  controller do
    def scoped_collection
      super.includes(:user, comment: [:user, :work])
    end
  end

  index do
    id_column
    column 'Œuvre' do |report|
      link_to report.comment.work.title, admin_work_path(report.comment.work)
    end
    column 'Commentaire' do |report|
      truncate(strip_tags(report.comment.content), length: 120)
    end
    column 'Auteur' do |report|
      link_to report.comment.user.username, admin_user_path(report.comment.user)
    end
    column 'Signalé par' do |report|
      link_to report.user.username, admin_user_path(report.user)
    end
    column :reason do |report|
      status_tag report.reason
    end
    column :status do |report|
      status_tag report.status
    end
    column :created_at
    actions defaults: true do |report|
      if report.pending?
        item t('active_admin.comment_reports.moderate'), moderate_admin_comment_report_path(report),
             method: :put, data: { confirm: t('active_admin.comment_reports.moderate_confirm') }
        item t('active_admin.comment_reports.dismiss'), dismiss_admin_comment_report_path(report), method: :put
      end
    end
  end

  show do
    attributes_table do
      row :id
      row :reason do |report|
        status_tag report.reason
      end
      row :message
      row :status do |report|
        status_tag report.status
      end
      row 'Signalé par' do |report|
        link_to report.user.username, admin_user_path(report.user)
      end
      row :created_at
    end

    panel 'Commentaire signalé' do
      comment = resource.comment
      attributes_table_for comment do
        row 'Commentaire' do
          link_to "##{comment.id}", admin_user_comment_path(comment)
        end
        row 'Œuvre' do
          link_to comment.work.title, admin_work_path(comment.work)
        end
        row 'Auteur' do
          link_to comment.user.username, admin_user_path(comment.user)
        end
        row :visibility
        row :spoiler
        row :moderated_at
        # The content is rich text written by a user: it is sanitized before being rendered
        row :content do
          sanitize(comment.content)
        end
        row 'Signalements' do
          comment.reports.count
        end
      end
    end

    if resource.pending?
      render 'active_admin/shared/comment_modal',
             id: 'moderate-comment-modal',
             title: t('active_admin.comment_reports.moderate_one.title', username: resource.comment.user.username),
             text: t('active_admin.comment_reports.moderate_one.text'),
             submit_label: t('active_admin.comment_reports.moderate'),
             url: moderate_admin_comment_report_path(resource),
             method: :put,
             danger: true
    end
  end

  action_item :moderate, only: :show, if: proc { resource.pending? } do
    button_tag t('active_admin.comment_reports.moderate'),
               type: 'button',
               class: 'action-item-button',
               data: { modal_target: 'moderate-comment-modal', modal_show: 'moderate-comment-modal' }
  end

  action_item :dismiss, only: :show, if: proc { resource.pending? } do
    link_to t('active_admin.comment_reports.dismiss'), dismiss_admin_comment_report_path(resource), method: :put
  end

  # The comment goes back to its author as a private note, and all its pending reports are resolved.
  # Its author is told by email, with the reason of this report and the comment of the admin if any
  member_action :moderate, method: :put do
    resource.comment.moderate!(reason: resource.reason, comment: params[:comment])
    redirect_to admin_comment_reports_path, notice: t('active_admin.comment_reports.moderated')
  end

  member_action :dismiss, method: :put do
    resource.update!(status: :dismissed)
    redirect_to admin_comment_reports_path, notice: t('active_admin.comment_reports.dismissed')
  end
end

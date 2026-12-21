# frozen_string_literal: true

# Registered under another name: ActiveAdmin already registers its own comments as admin/comments
ActiveAdmin.register Comment, as: 'UserComment' do
  menu label: 'Commentaires', priority: 5

  actions :index, :show
  config.batch_actions = false

  filter :content, label: 'Contenu'
  filter :work_title, as: :string, label: 'Œuvre'
  filter :user_username, as: :string, label: 'Auteur'
  filter :spoiler
  filter :moderated_at
  filter :created_at

  scope :all, default: true
  scope('Publics', &:published)
  scope('Masqués') { |comments| comments.where.not(moderated_at: nil) }
  scope('Signalés') { |comments| comments.where(id: CommentReport.pending.select(:comment_id)) }

  controller do
    # Only what the community can read, or could when it was reported or moderated: the private notes stay private
    def scoped_collection
      comments = super
      comments.where(visibility: Comment::PUBLIC)
              .or(comments.where.not(moderated_at: nil))
              .or(comments.where(id: CommentReport.select(:comment_id)))
              .includes(:user, :work)
    end
  end

  index title: 'Commentaires' do
    # One grouped query for the whole page rather than one per comment
    pending_reports_counts = CommentReport.pending.where(comment_id: collection.map(&:id)).group(:comment_id).count

    id_column
    column 'Œuvre' do |comment|
      link_to comment.work.title, admin_work_path(comment.work)
    end
    column 'Auteur' do |comment|
      link_to comment.user.username, admin_user_path(comment.user)
    end
    column 'Commentaire' do |comment|
      truncate(comment.plain_content, length: 120)
    end
    column :visibility do |comment|
      status_tag comment.moderated_at? ? 'masqué' : comment.visibility
    end
    column :spoiler
    column 'Signalements en attente' do |comment|
      pending_reports_counts.fetch(comment.id, 0)
    end
    column :created_at
    actions
  end

  show title: proc { |comment| "Commentaire ##{comment.id}" } do
    attributes_table do
      row 'Œuvre' do |comment|
        link_to comment.work.title, admin_work_path(comment.work)
      end
      row 'Auteur' do |comment|
        link_to comment.user.username, admin_user_path(comment.user)
      end
      row :visibility
      row :spoiler
      row :moderated_at
      # The content is rich text written by a user: it is sanitized before being rendered
      row :content do |comment|
        sanitize(comment.content)
      end
      row :created_at
      row :updated_at
    end

    panel 'Signalements' do
      if resource.reports.empty?
        para 'Aucun signalement.'
      else
        table_for resource.reports.includes(:user).order(created_at: :desc) do
          column 'Signalement' do |report|
            link_to "##{report.id}", admin_comment_report_path(report)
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
        end
      end
    end
  end
end

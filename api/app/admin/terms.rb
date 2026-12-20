# frozen_string_literal: true

ActiveAdmin.register Term do
  menu priority: 7

  # Accepted versions are kept as a proof of consent: they cannot be deleted
  actions :all, except: [:destroy]

  permit_params :document,
                :effective_at,
                :version

  filter :effective_at
  filter :version

  index do
    selectable_column
    id_column
    column :version
    column :effective_at
    column(:users_count, &:user_terms_count)
    column :created_at
    actions
  end

  show do
    attributes_table do
      row :version
      row :effective_at
      row(:users_count, &:user_terms_count)
      row :document do |term|
        # Versions created before the PDF documents have none
        if term.document.attached?
          link_to(t('active_admin.view_file'), rails_blob_path(term.document), target: '_blank', rel: 'noopener')
        end
      end
      row :created_at
      row :updated_at
    end
  end

  form do |f|
    f.inputs do
      f.input :version
      f.input :effective_at, as: :date_picker
      f.input :document, as: :file,
                         input_html: { accept: 'application/pdf' },
                         hint: f.object.document.attached? ? f.object.document.filename.to_s : 'PDF, 10 Mo maximum'
    end

    f.actions
  end
end

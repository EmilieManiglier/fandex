# frozen_string_literal: true

ActiveAdmin.register Work do
  menu priority: 2

  permit_params :banner,
                :banner_image,
                :custom_genres,
                :franchise_id,
                :original_language,
                :poster,
                :poster_image,
                :release_date,
                :remove_banner_image,
                :remove_poster_image,
                :slug,
                :source,
                :status,
                :synopsis,
                :title,
                :tmdb_id,
                :tmdb_rating,
                :anilist_id,
                :anilist_rating,
                :work_type,
                alternative_titles: [],
                genre_ids: []

  filter :title
  filter :slug
  filter :work_type
  filter :status
  filter :franchise
  filter :release_date
  filter :global_rating

  index do
    selectable_column
    id_column
    column :title
    column :slug
    column :status
    column :work_type
    actions
  end

  show do
    attributes_table do
      row :title
      row :slug
      row :work_type
      row :status
      row :source
      row :synopsis
      row :release_date
      row :original_language
      row :global_rating
      row :tmdb_rating
      row :tmdb_id
      row :anilist_rating
      row :anilist_id
      row :franchise
      row :alternative_titles
      row :genres do |work|
        work.genres.map(&:name).join(', ')
      end
      row :poster do |work|
        if work.poster_image.attached?
          image_tag(work.poster_image, style: 'max-height: 200px')
        elsif work.poster.present?
          image_tag(work.poster, style: 'max-height: 200px')
        end
      end
      row :banner do |work|
        if work.banner_image.attached?
          image_tag(work.banner_image, style: 'max-height: 200px')
        elsif work.banner.present?
          image_tag(work.banner, style: 'max-height: 200px')
        end
      end
    end
  end

  form do |f|
    f.inputs do
      f.input :title
      f.input :slug
      f.input :work_type, as: :select, collection: Work.work_types.keys
      f.input :status, as: :select, collection: Work.statuses.keys
      f.input :source, as: :select, collection: Work.sources.keys
      f.input :synopsis, as: :rich_text_area
      f.input :release_date, as: :date_picker
      f.input :original_language
      f.input :tmdb_rating
      f.input :tmdb_id
      f.input :anilist_rating
      f.input :anilist_id
      f.input :franchise
      f.input :genres, as: :check_boxes, collection: Genre.order(:name)
      f.input :custom_genres, as: :string,
                              label: 'Nouveaux genres',
                              hint: 'Créer de nouveaux genres (séparer par des virgules)'
      f.input :alternative_titles, as: :string, input_html: { value: f.object.alternative_titles&.join(', ') },
                                   hint: 'Séparer les titres par des virgules'

      f.inputs 'Images' do
        if f.object.poster_image.attached?
          f.input :poster_image, as: :file, hint: image_tag(f.object.poster_image, style: 'max-height: 150px')
          f.input :remove_poster_image, as: :boolean, label: 'Supprimer le poster uploadé'
        else
          f.input :poster_image, as: :file,
                                 hint: f.object.poster.present? ? "URL TMDB actuelle: #{f.object.poster}" : nil
        end
        f.input :poster, label: 'Poster URL (TMDB)', hint: "Utilisé uniquement si aucune image n'est uploadée"

        if f.object.banner_image.attached?
          f.input :banner_image, as: :file, hint: image_tag(f.object.banner_image, style: 'max-height: 150px')
          f.input :remove_banner_image, as: :boolean, label: 'Supprimer la bannière uploadée'
        else
          f.input :banner_image, as: :file,
                                 hint: f.object.banner.present? ? "URL TMDB actuelle: #{f.object.banner}" : nil
        end
        f.input :banner, label: 'Banner URL (TMDB)', hint: "Utilisé uniquement si aucune image n'est uploadée"
      end
    end
    f.actions
  end

  # Handle alternative_titles conversion from comma-separated string
  controller do
    def update
      handle_alternative_titles
      handle_custom_genres
      handle_image_removal
      super
    end

    def create
      handle_alternative_titles
      handle_custom_genres
      super
    end

    private

    def handle_alternative_titles
      return unless params[:work][:alternative_titles].is_a?(String)

      params[:work][:alternative_titles] = params[:work][:alternative_titles]
                                           .split(',')
                                           .map(&:strip)
                                           .compact_blank
    end

    def handle_custom_genres
      custom_genres_input = params[:work].delete(:custom_genres)

      # Filter out empty values from checkbox (Rails includes hidden field with empty value)
      if params[:work][:genre_ids].present?
        params[:work][:genre_ids] = params[:work][:genre_ids].compact_blank.map(&:to_i)
      end

      return if custom_genres_input.blank?

      new_genre_ids = custom_genres_input.split(',').map(&:strip).compact_blank.map do |genre_name|
        genre = Genre.find_or_create_by(name: genre_name) do |g|
          g.slug = genre_name.parameterize
        end
        genre.id
      end

      # Merge with existing selected genre_ids
      params[:work][:genre_ids] ||= []
      params[:work][:genre_ids] = (params[:work][:genre_ids] + new_genre_ids).uniq
    end

    def handle_image_removal
      resource.poster_image.purge if params[:work][:remove_poster_image] == '1'
      resource.banner_image.purge if params[:work][:remove_banner_image] == '1'
    end
  end
end

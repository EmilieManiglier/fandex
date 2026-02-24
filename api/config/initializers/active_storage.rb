# frozen_string_literal: true

# This is needed to allow PDF files to be processed by Active Storage inside Docker in Recette/Production environments
Rails.application.config.active_storage.variable_content_types << 'application/pdf'

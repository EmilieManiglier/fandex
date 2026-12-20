# frozen_string_literal: true

# Term Serializer
class TermSerializer < ApplicationSerializer
  identifier :id

  fields :effective_at,
         :version,
         :document_url

  field(:has_accepted_last_version) do |term, options|
    options[:user].present? && options[:user].user_terms.exists?(term_id: term.id)
  end
end

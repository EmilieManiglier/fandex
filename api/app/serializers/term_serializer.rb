# frozen_string_literal: true

# Term Serializer
class TermSerializer < ApplicationSerializer
  identifier :id

  fields :effective_at,
         :version,
         :document_url

  field(:has_accepted_last_version) do |term, options|
    options[:user].present? && options[:user].terms.present? && options[:user].terms.map(&:id).include?(term.id)
  end
end

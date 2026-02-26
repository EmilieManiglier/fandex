# frozen_string_literal: true

user = User.find_by(email: 'user@fandex.fr')

term = Term.new(
  version: 1,
  effective_at: Time.zone.now
)

user.terms << term

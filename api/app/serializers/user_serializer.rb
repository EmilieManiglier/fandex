# frozen_string_literal: true

# User Serializer. The default view is public (e.g. a comment author): the real name is only
# included when the user chose to publish it. The private view is only for the signed in user themselves
class UserSerializer < ApplicationSerializer
  fields :username

  field :avatar, &:avatar_url
  field :firstname, if: ->(_field_name, user, _options) { user.show_real_name? }
  field :lastname, if: ->(_field_name, user, _options) { user.show_real_name? }

  view :private do
    fields :admin,
           :created_at,
           :email,
           :firstname,
           :hidden_content,
           :lastname,
           # Whether the releases of the listed works are sent by email after a while without visit
           :release_email_notifications,
           :show_real_name,
           # New email chosen on the profile, waiting for its confirmation code
           :unconfirmed_email,
           # Lets the front app wait for the delay between two codes
           :confirmation_sent_at

    # null rather than the empty string default, so that the front app can tell an object from no avatar
    field :avatar_options, default: nil
  end
end

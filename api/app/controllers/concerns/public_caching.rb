# frozen_string_literal: true

# Renders the responses of the signed out visitors from PublicCache: they all get the same one. A signed in user
# always gets a fresh response, holding their own statuses and hiding their hidden content.
module PublicCaching
  extend ActiveSupport::Concern

  private

  # The block builds the response, or returns nil for a 404. Without `cache`, the response is always built: for
  # requests hardly ever sent twice, whose entries would only push the useful ones out of the cache.
  def render_public_json(*key, cache: true, &)
    json = current_user || !cache ? yield : PublicCache.fetch(controller_path, action_name, *key, &)
    return render404 if json.nil?

    render json: json, status: :ok
  end
end

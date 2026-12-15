# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FranchiseExternalId do
  describe 'validations' do
    let!(:external_id) { create(:franchise_external_id, source: 'tmdb', external_id: 119) }

    it 'rejects an external id already used by the same source' do
      expect(build(:franchise_external_id, source: 'tmdb', external_id: 119)).not_to be_valid
    end

    it 'accepts the same external id for another source' do
      expect(build(:franchise_external_id, source: 'anilist', external_id: external_id.external_id)).to be_valid
    end
  end
end

# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DataExportHelper do
  describe '#data_export_label' do
    let(:user) { create(:user) }
    let(:season) { Season.create!(work: create(:work, work_type: 'serie'), number: 1) }
    let(:export) { UserDataExport.call(user: user) }

    before do
      work = create(:work)
      create(:list_work, list: user.favorites_list, work: work)
      UserSeasonEntry.create!(user: user, list: user.favorites_list, season: season)
      Rating.create!(user: user, season: season, score: 6)
      create(:work_rating, user: user, work: work)
      create(:work_progress, user: user)
      create(:work_watch_date, user: user, work: work)
      create(:comment, user: user, work: work)
    end

    # Collects the field names, without the keys of the works and seasons references (formatted apart) nor the keys
    # of the values which are objects
    def field_names(value, parent_key = nil)
      return [] if ['work', 'season', 'hidden_languages_by_work_type', 'generated_avatar'].include?(parent_key)

      case value
      when Hash then value.flat_map { |key, nested| [key, *field_names(nested, key)] }
      when Array then value.flat_map { field_names(it, parent_key) }
      else []
      end
    end

    it 'has a label for every exported field' do
      fields = field_names(export).uniq - export.keys - ['works', 'seasons']
      expect(fields.reject { I18n.exists?("data_export.fields.#{it}") }).to be_empty
    end
  end

  describe '#data_export_value' do
    it 'shows a missing value as a dash' do
      expect(helper.data_export_value('description', nil)).to eq('—')
    end

    it 'translates the booleans' do
      expect(helper.data_export_value('public', true)).to eq('Oui')
    end

    it 'formats the dates in French' do
      expect(helper.data_export_value('added_at', '2026-03-14T15:09:00+01:00')).to eq('14 mars 2026 à 15h09')
    end

    it 'translates the known values' do
      expect(helper.data_export_value('status', 'to_watch')).to eq('À voir')
    end

    it 'shows the hidden content with the names of the types and languages' do
      expect(helper.data_export_value('hidden_languages_by_work_type', { 'movie' => ['ja', 'ko'] }))
        .to eq('Film : japonais, coréen')
    end
  end

  describe '#data_export_work' do
    it 'shows the title, season and type of the work' do
      work = { 'title' => 'Arcane', 'work_type' => 'serie', 'season_number' => 2 }
      expect(helper.data_export_work(work)).to eq('Arcane — Saison 2 (Série)')
    end
  end
end

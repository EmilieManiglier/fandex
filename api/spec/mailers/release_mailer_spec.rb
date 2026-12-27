# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ReleaseMailer do
  describe '#releases' do
    let(:user) { create(:user, username: 'Jane') }
    let(:movie) { create(:work, title: 'Dune', slug: 'dune', work_type: 'movie') }
    let(:notifications) { [create(:notification, user: user, work: movie, released_on: Date.new(2026, 12, 21))] }
    let(:mail) { described_class.releases(user, notifications) }

    it 'is sent to the user' do
      expect(mail.to).to eq([user.email])
    end

    it 'names the work in its title when a single work is released' do
      expect(mail.subject).to end_with('« Dune » vient de sortir')
    end

    it 'gives the release date' do
      expect(mail.text_part.body.decoded).to include('Film · sortie le 21 décembre 2026')
    end

    it 'links to the page of the work' do
      expect(mail.text_part.body.decoded).to include("#{ENV.fetch('WEB_BASE_URL')}/catalogue/dune")
    end

    it 'links to the preferences to turn the emails off' do
      expect(mail.html_part.body.decoded).to include("#{ENV.fetch('WEB_BASE_URL')}/profil/mes-preferences")
    end

    it 'shows the poster of the work' do
      expect(mail.html_part.body.decoded).to include('src="https://example.com/poster.jpg"')
    end

    it 'leaves out a poster which is not a web URL' do
      movie.update!(poster: 'javascript:alert(1)')
      expect(mail.html_part.body.decoded).not_to include('javascript:')
    end

    it 'leaves out a poster which is not a valid URL' do
      movie.update!(poster: 'https://exa mple.com/<poster>.jpg')
      expect(mail.html_part.body.decoded).not_to include('exa mple.com')
    end

    it 'escapes the HTML of the titles' do
      movie.update!(title: '<script>alert("xss")</script>')
      expect(mail.html_part.body.decoded).not_to include('<script>')
    end

    context 'with a season' do
      let(:season) do
        create(:work, title: 'Saison 3', work_type: 'serie', season_number: 3,
                      parent_work: create(:work, title: 'The Bear', work_type: 'serie'))
      end
      let(:notifications) { [create(:notification, user: user, work: season)] }

      it 'names the season after its main work' do
        expect(mail.subject).to end_with('« The Bear - Saison 3 » vient de sortir')
      end
    end

    context 'with several works' do
      before { notifications << create(:notification, user: user, work: create(:work, title: 'Arcane')) }

      it 'counts the works in its title' do
        expect(mail.subject).to end_with('2 œuvres que vous suivez viennent de sortir')
      end

      it 'lists every work' do
        expect(mail.text_part.body.decoded).to include('Arcane')
      end
    end
  end
end

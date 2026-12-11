# frozen_string_literal: true

require 'rails_helper'

RSpec.describe WorkSearchColumns do
  describe '.compute' do
    subject(:columns) do
      described_class.compute(title: 'Le Château', slug: 'le-chateau', alternative_titles: ['Hauru', ' ', 'Ōkami'],
                              synopsis: "Une  jeune\nfille")
    end

    it 'normalizes the title' do
      expect(columns[:search_title]).to eq('le chateau')
    end

    it 'separates alternative titles with new lines and drops blank ones' do
      expect(columns[:search_alternative_titles]).to eq("hauru\nokami")
    end

    it 'normalizes the slug like the other fields' do
      columns = described_class.compute(title: 'Déjà vu', slug: 'Déjà-Vu', alternative_titles: [], synopsis: nil)

      expect(columns).to include(search_slug: 'deja-vu', search_document: "deja vu\ndeja-vu")
    end

    it 'builds the search document with one field per line' do
      expect(columns[:search_document]).to eq("le chateau\nhauru\nokami\nle-chateau\nune jeune fille")
    end
  end

  describe '.refresh_all' do
    let!(:work) do
      create(:work, title: 'Le Château', slug: 'chateau', alternative_titles: ['Hauru', 'Howl'],
                    synopsis: '<p>Une <strong>jeune</strong> chapelière</p>')
    end
    let!(:expected_columns) { work.reload.attributes.slice(*described_class::COLUMNS.map(&:to_s)) }
    let!(:other_work) { create(:work, title: 'Other') }

    def clear_columns(*works)
      Work.where(id: works.map(&:id)).update_all(search_title: nil, search_alternative_titles: nil, # rubocop:disable Rails/SkipsModelValidations
                                                 search_document: nil)
    end

    it 'computes the same values as the model callback' do
      clear_columns(work)
      described_class.refresh_all

      expect(work.reload.attributes.slice(*described_class::COLUMNS.map(&:to_s))).to eq(expected_columns)
    end

    it 'only processes works without search columns by default' do
      clear_columns(work)

      expect(described_class.refresh_all).to eq(1)
    end

    it 'treats a work as missing as soon as one of its search columns is empty' do
      Work.where(id: work.id).update_all(search_slug: nil) # rubocop:disable Rails/SkipsModelValidations

      expect(described_class.refresh_all).to eq(1)
    end

    it 'processes every work when only_missing is false' do
      expect(described_class.refresh_all(only_missing: false)).to eq(Work.count)
    end

    it 'processes works across several batches' do
      stub_const("#{described_class}::BATCH_SIZE", 1)
      clear_columns(work, other_work)

      expect(described_class.refresh_all).to eq(2)
    end

    context 'when a work changes between the read and the write of its batch' do
      let(:reads) { [] }

      # Runs the concurrent change right after the batch reads listed in change_on_reads
      def change_after_read(change_on_reads: [1])
        allow(described_class).to receive(:fetch_rows).and_wrap_original do |original, *args, **kwargs|
          rows = original.call(*args, **kwargs)
          reads << rows.pluck('id')
          yield if change_on_reads.include?(reads.size)
          rows
        end
      end

      it 'keeps the columns computed by the model when the work attributes were saved meanwhile' do
        clear_columns(work)
        change_after_read { described_class_work.update!(title: 'Nouveau Titre') }

        described_class.refresh_all

        expect(work.reload.search_title).to eq('nouveau titre')
      end

      it 'does not count a work already refreshed by the model' do
        clear_columns(work)
        change_after_read { described_class_work.update!(title: 'Nouveau Titre') }

        expect(described_class.refresh_all).to eq(0)
      end

      it 'keeps the synopsis saved through the model meanwhile' do
        change_after_read { described_class_work.update!(synopsis: '<p>Nouveau résumé</p>') }

        described_class.refresh_all(only_missing: false)

        expect(work.reload.search_document).to end_with("\nnouveau resume")
      end

      it 'recomputes a work whose synopsis changed without going through the model' do
        change_after_read do
          ActionText::RichText.where(record: work, name: 'synopsis').update_all(body: '<p>Texte direct</p>') # rubocop:disable Rails/SkipsModelValidations
        end

        described_class.refresh_all(only_missing: false)

        expect(work.reload.search_document).to end_with("\ntexte direct")
      end

      it 're-reads only the rows that changed' do
        change_after_read { described_class_work.update!(title: 'Nouveau Titre') }

        described_class.refresh_all(only_missing: false)

        expect(reads.second).to eq([work.id])
      end

      context 'when the work keeps changing' do
        before do
          allow(Rails.logger).to receive(:warn)
          change_after_read(change_on_reads: (1..described_class::MAX_ATTEMPTS).to_a) do
            Work.where(id: work.id).update_all(title: "Titre #{SecureRandom.hex(4)}") # rubocop:disable Rails/SkipsModelValidations
          end
        end

        it 'gives up after the maximum number of attempts without writing a stale snapshot' do
          expect(described_class.refresh_all(only_missing: false)).to eq(Work.count - 1)
        end

        it 'logs the works left unrefreshed' do
          described_class.refresh_all(only_missing: false)

          expect(Rails.logger).to have_received(:warn).with(/works #{work.id} not refreshed/)
        end
      end

      def described_class_work
        Work.find(work.id)
      end
    end
  end
end

# frozen_string_literal: true

require 'rails_helper'

RSpec.describe List do
  describe 'validations' do
    it 'is valid with valid attributes' do
      list = build(:list)
      expect(list).to be_valid
    end

    it 'is not valid without a name' do
      list = build(:list, name: nil)
      expect(list).not_to be_valid
    end

    it 'is valid with a 70 characters name' do
      expect(build(:list, name: 'a' * 70, slug: nil)).to be_valid
    end

    it 'is not valid with a name longer than 70 characters' do
      expect(build(:list, name: 'a' * 71, slug: nil)).not_to be_valid
    end

    it 'is not valid without a slug' do
      list = build(:list, slug: nil, name: nil)
      expect(list).not_to be_valid
    end

    it 'is not valid with duplicate slug for same user' do
      user = create(:user)
      create(:list, user: user, slug: 'my-list')
      duplicate_list = build(:list, user: user, slug: 'my-list')
      expect(duplicate_list).not_to be_valid
    end

    it 'allows same slug for different users' do
      user1 = create(:user)
      user2 = create(:user)
      create(:list, user: user1, slug: 'my-list')
      list2 = build(:list, user: user2, slug: 'my-list')
      expect(list2).to be_valid
    end
  end

  describe 'name uniqueness' do
    let(:user) { create(:user) }

    it 'is not valid with the name of a default list of the same user' do
      expect(build(:list, user: user, name: 'Vu', slug: nil)).not_to be_valid
    end

    it 'adds an error to the name' do
      list = build(:list, user: user, name: 'Vu', slug: nil)
      list.valid?

      expect(list.errors[:name]).to include('est déjà utilisé par une autre de vos listes')
    end

    it 'is case insensitive' do
      create(:list, user: user, name: 'Mes animés')
      expect(build(:list, user: user, name: 'MES ANIMÉS', slug: nil)).not_to be_valid
    end

    it 'allows the same name for different users' do
      create(:list, user: create(:user), name: 'Mes animés')
      expect(build(:list, user: user, name: 'Mes animés')).to be_valid
    end

    it 'allows the name of a default list once it is renamed' do
      user.lists.find_by(slug: 'watched').update!(name: 'Déjà vus')
      expect(build(:list, user: user, name: 'Vu', slug: nil)).to be_valid
    end

    it 'is not valid with the favorites list name' do
      expect(build(:list, user: user, name: 'FAVORIS', slug: nil)).not_to be_valid
    end

    it 'adds a reserved error for the favorites list name' do
      list = build(:list, user: user, name: 'Favoris', slug: nil)
      list.valid?

      expect(list.errors.details[:name]).to eq([{ error: :reserved }])
    end

    it 'keeps the favorites list valid' do
      expect(user.favorites_list).to be_valid
    end

    it 'prevents renaming a list with the name of another list' do
      list = create(:list, user: user, name: 'Mes animés')
      expect(list.update(name: 'À voir')).to be false
    end
  end

  describe 'favorites slug validation' do
    let(:user) { create(:user) }
    let(:list) { build(:list, user: user, slug: 'favorites', is_auto_list: false) }

    it 'prevents creating a list with favorites slug when is_auto_list is false' do
      expect(list).not_to be_valid
    end

    it 'adds an error to the reserved slug' do
      list.valid?

      expect(list.errors[:slug]).to include('is reserved for the default favorites list')
    end

    it 'allows creating a list with favorites slug when is_auto_list is true' do
      # Use delete to bypass the before_destroy callback that prevents favorites deletion
      user.favorites_list.delete
      favorites_list = build(:list, :favorites, user: user)
      expect(favorites_list).to be_valid
    end

    it 'allows a custom list with the to watch slug once the default list is deleted' do
      # Deleted before default lists were locked: delete bypasses the callback preventing it
      user.lists.find_by(slug: 'to-watch').delete
      expect(build(:list, user: user, slug: 'to-watch')).to be_valid
    end
  end

  describe 'deletion' do
    let(:list) { create(:list) }

    before do
      create(:list_work, list: list)
      list.destroy!
    end

    it 'deletes its works' do
      expect(ListWork.where(list_id: list.id)).to be_empty
    end
  end

  describe 'favorites deletion' do
    let(:user) { create(:user) }

    it 'prevents deleting the favorites list on its own' do
      expect(user.favorites_list.destroy).to be(false)
    end

    it 'deletes the favorites list along with its user' do
      favorites_list = user.favorites_list
      user.destroy!
      expect(described_class.exists?(favorites_list.id)).to be(false)
    end
  end

  describe '#favorites?' do
    it 'returns true for favorites list' do
      list = build(:list, :favorites)
      expect(list.favorites?).to be true
    end

    it 'returns false for regular list' do
      list = build(:list)
      expect(list.favorites?).to be false
    end
  end

  describe '#default_name?' do
    let(:user) { create(:user) }
    let(:watched_list) { user.lists.find_by(slug: 'watched') }

    it 'returns true for a default list with its default name' do
      expect(watched_list.default_name?).to be true
    end

    it 'returns false once the default list is renamed' do
      watched_list.update!(name: 'Déjà vus')
      expect(watched_list.default_name?).to be false
    end

    it 'returns false for a custom list using a default name' do
      expect(build(:list, slug: 'watched', name: 'Vu').default_name?).to be false
    end
  end

  describe '#exclusive_list_slug' do
    it 'returns watched for the to watch list' do
      expect(build(:list, :to_watch).exclusive_list_slug).to eq('watched')
    end

    it 'returns to watch for the watched list' do
      expect(build(:list, :watched).exclusive_list_slug).to eq('to-watch')
    end

    it 'returns nil for the favorites list' do
      expect(build(:list, :favorites).exclusive_list_slug).to be_nil
    end

    it 'returns nil for a custom list using a similar slug' do
      expect(build(:list, slug: 'watched', is_auto_list: false).exclusive_list_slug).to be_nil
    end
  end

  describe 'prevent default list deletion' do
    let(:user) { create(:user) }

    described_class::DEFAULT_LISTS.each_key do |default_slug|
      it "prevents deleting the #{default_slug} default list" do
        expect(user.lists.find_by!(slug: default_slug).destroy).to be false
      end

      it "keeps the #{default_slug} default list" do
        user.lists.find_by!(slug: default_slug).destroy

        expect(user.lists.exists?(slug: default_slug)).to be true
      end
    end

    it 'adds an error when deleting a default list' do
      list = user.favorites_list
      list.destroy

      expect(list.errors[:base]).to include('Cannot delete a default list')
    end

    it 'allows renaming the watched default list' do
      expect(user.lists.find_by!(slug: 'watched').update(name: 'Déjà vus')).to be true
    end

    it 'allows deleting regular lists' do
      list = create(:list, user: user)

      expect(list.destroy).to be_truthy
    end

    it 'removes deleted regular lists' do
      list = create(:list, user: user)
      list.destroy

      expect(described_class.find_by(id: list.id)).to be_nil
    end
  end

  describe 'associations' do
    it 'belongs to user' do
      association = described_class.reflect_on_association(:user)
      expect(association.macro).to eq :belongs_to
    end

    it 'has many list_works' do
      association = described_class.reflect_on_association(:list_works)
      expect(association.macro).to eq :has_many
    end

    describe 'works association' do
      let(:association) { described_class.reflect_on_association(:works) }

      it 'has many works' do
        expect(association.macro).to eq :has_many
      end

      it 'uses list_works as the join association' do
        expect(association.options[:through]).to eq :list_works
      end
    end
  end

  describe 'slug generation' do
    let(:user) { create(:user) }

    it 'generates slug from name when slug is blank' do
      list = build(:list, name: 'My Great List', slug: nil)
      list.valid?
      expect(list.slug).to eq('my-great-list')
    end

    it 'regenerates the slug when renaming a custom list' do
      list = create(:list, user: user, name: 'Old Name')
      list.update!(name: 'New Name')
      expect(list.slug).to eq('new-name')
    end

    it 'keeps the slug when renaming a default list' do
      list = user.lists.find_by(slug: 'watched')
      list.update!(name: 'Déjà vus')
      expect(list.slug).to eq('watched')
    end
  end

  describe 'scopes' do
    let(:user) { create(:user) }
    let!(:custom_list) { create(:list, user: user) }

    it '.custom returns custom lists' do
      expect(user.lists.custom).to include(custom_list)
    end

    it '.custom excludes auto lists' do
      expect(user.lists.custom).not_to include(user.favorites_list)
    end

    it '.default_lists returns the default lists' do
      expect(user.lists.default_lists.pluck(:slug)).to contain_exactly('favorites', 'to-watch', 'watched')
    end

    it '.default_first orders default lists before custom lists' do
      expect(user.lists.default_first.last).to eq(custom_list)
    end
  end

  describe '.status_work_ids_for' do
    let(:user) { create(:user) }
    let(:main_work) { create(:work, work_type: 'serie') }
    let(:season) { create(:work, work_type: 'serie', parent_work: main_work, season_number: 1) }
    let(:to_watch_work) { create(:work) }

    before do
      user.lists.find_by!(slug: described_class::WATCHED_SLUG).list_works.create!(work: main_work)
      user.lists.find_by!(slug: described_class::TO_WATCH_SLUG).list_works.create!(work: to_watch_work)
    end

    it 'returns the ids of the works by list, with the main works of seasons' do
      expect(described_class.status_work_ids_for(user: user, works: [season, to_watch_work]))
        .to eq('to-watch' => Set[to_watch_work.id], 'watched' => Set[main_work.id])
    end

    it 'returns nil without user' do
      expect(described_class.status_work_ids_for(user: nil, works: [main_work])).to be_nil
    end

    it 'ignores the lists of other users' do
      expect(described_class.status_work_ids_for(user: create(:user), works: [main_work]).values).to all(be_empty)
    end
  end
end

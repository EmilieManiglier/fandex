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
      user.favorites_list&.delete
      favorites_list = build(:list, :favorites, user: user)
      expect(favorites_list).to be_valid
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

  describe 'prevent favorites deletion' do
    let(:user) { create(:user) }
    let(:favorites_list) { user.favorites_list }

    it 'prevents deleting the favorites list' do
      expect(favorites_list.destroy).to be false
    end

    it 'adds an error when deleting the favorites list' do
      favorites_list.destroy

      expect(favorites_list.errors[:base]).to include('Cannot delete the favorites list')
    end

    it 'keeps the favorites list' do
      favorites_list.destroy

      expect(user.reload.favorites_list).to be_present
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
    it 'generates slug from name when slug is blank' do
      list = build(:list, name: 'My Great List', slug: nil)
      list.valid?
      expect(list.slug).to eq('my-great-list')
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
  end
end

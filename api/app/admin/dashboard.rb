# frozen_string_literal: true

ActiveAdmin.register_page 'Dashboard' do
  menu priority: 1, label: proc { I18n.t('active_admin.dashboard') }

  content title: proc { I18n.t('active_admin.dashboard') } do
    div class: 'grid grid-cols-1 md:grid-cols-4 md:gap-5' do
      panel 'Total Works' do
        div class: 'text-5xl' do
          span Work.count
        end
      end

      panel 'Films' do
        div class: 'text-5xl' do
          span Work.where(work_type: 'movie').count
        end
      end

      panel 'Séries' do
        div class: 'text-5xl' do
          span Work.where(work_type: 'serie').count
        end
      end

      panel 'Animés' do
        div class: 'text-5xl' do
          span Work.where(work_type: 'anime').count
        end
      end
    end
  end
end

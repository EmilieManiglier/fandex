# frozen_string_literal: true

ActiveAdmin.register_page 'Dashboard' do
  menu priority: 1, label: proc { I18n.t('active_admin.dashboard') }

  content title: proc { I18n.t('active_admin.dashboard') } do
    div class: 'grid grid-cols-1 md:grid-cols-5 md:gap-5' do
      panel I18n.t('active_admin.custom_dashboard.user_count') do
        div class: 'text-5xl' do
          span User.count
        end
      end
    end
  end
end

# frozen_string_literal: true

module Api
  module V1
    # Download of the personal data of the current user (see UserDataExport): a JSON file to reuse them,
    # or a standalone HTML page to read them
    class DataExportsController < ApiController
      before_action :require_authentication

      def show
        # Personal data: never kept by a browser or proxy cache
        response.headers['Cache-Control'] = 'no-store'
        export = UserDataExport.call(user: current_user)

        respond_to do |format|
          format.json { send_data JSON.pretty_generate(export), type: :json, filename: filename('json') }
          format.html { send_data readable_page(export), type: :html, filename: filename('html') }
        end
      end

      private

      def require_authentication
        render401 unless current_user
      end

      # Rendered apart: the API controllers do not render views
      def readable_page(export)
        ApplicationController.render(template: 'data_exports/show', layout: false, assigns: { export: export })
      end

      def filename(extension)
        "fandex-mes-donnees-#{Date.current.iso8601}.#{extension}"
      end
    end
  end
end

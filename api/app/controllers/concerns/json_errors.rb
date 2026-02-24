# frozen_string_literal: true

# Captures the app backend errors
module JsonErrors
  extend ActiveSupport::Concern

  # rubocop:disable Metrics/BlockLength
  included do
    rescue_from StandardError, with: :render500_and_report_to_sentry
    rescue_from ActionController::InvalidAuthenticityToken, with: :render_invalid_authenticity_token
    rescue_from ActionController::ParameterMissing, with: :render400
    rescue_from ActiveRecord::RecordNotFound, with: :render404
    rescue_from ActiveRecord::RecordInvalid, with: :render422

    def render400(errors = 'required parameters invalid')
      render_errors(errors, 400)
    end

    def render401(errors = 'unauthorized access')
      render_errors(errors, 401)
    end

    def render_invalid_authenticity_token(errors = 'invalid_authenticity_token')
      render_errors(errors, 401)
    end

    def render403(errors = 'forbidden')
      render_errors(errors, 403)
    end

    def render404
      render_errors('not found', 404)
    end

    def render422(errors = 'record invalid')
      render_errors(errors, 422)
    end

    def render500(errors = 'internal server error')
      render_errors(errors, 500)
    end

    def render500_and_report_to_sentry(errors, client_message = 'Erreur serveur')
      if App::RunIn::STAGING || App::RunIn::PRODUCTION
        Sentry.set_tags(tech: 'rails')
        Sentry.set_tags(request_id: request.headers['X-Request-Id']) if request.headers['X-Request-Id'].present?

        if current_user.present?
          Sentry.set_user(
            id: current_user.id,
            email: current_user.email,
            ip_address: request.ip
          )
        else
          Sentry.set_user({})
        end

        Sentry.capture_exception(errors)
      end

      print_backtrace(errors)
      render_errors(client_message, 500)
    end

    def render_errors(errors, status = 400)
      data = {
        errors: Array.wrap(errors)
      }

      render json: data, status: status
    end

    def print_backtrace(errors)
      return if App::RunIn::PRODUCTION

      if errors.try(:backtrace)
        message = "\n\n|||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||\n\n"
        message += "\n\n#{errors.backtrace.join("\n")}\n\n"
        message += "\n\n|||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||\n\n"
        message += errors.message
        message += "\n\n|||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||||\n\n"

        Rails.logger.fatal(message)
      else
        Rails.logger.fatal(errors)
      end
    end
  end
  # rubocop:enable Metrics/BlockLength
end

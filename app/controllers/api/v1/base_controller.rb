module Api
  module V1
    # Everything under /api/v1: authenticated, CSRF-guarded JSON by default.
    class BaseController < ApplicationController
      include ActionController::Cookies
      include ErrorRendering
      # Reject forged cross-site requests before looking at credentials.
      include CsrfGuard
      include Authentication

      # Later rescue_from declarations take precedence.
      rescue_from StandardError, with: :render_internal_error
      rescue_from ActionController::ParameterMissing, ActionDispatch::Http::Parameters::ParseError,
        with: :render_bad_request

      private

      def render_bad_request(error)
        Rails.logger.info("#{self.class.name}##{action_name} bad request #{error.class}: #{error.message}")
        render_error(:bad_request, "Malformed request: #{error.message}", status: :bad_request)
      end

      def render_internal_error(error)
        Rails.logger.error(
          "#{self.class.name}##{action_name} #{error.class}: #{error.message}\n" \
          "#{Array(error.backtrace).first(15).join("\n")}"
        )
        render_error(:internal_error, "Something went wrong", status: :internal_server_error)
      end
    end
  end
end

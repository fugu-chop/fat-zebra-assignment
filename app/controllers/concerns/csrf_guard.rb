# CSRF defence for a cookie-authenticated JSON API (Rails API mode has no
# `*_authenticity_token`). Use SameSite=Strict cookie, along with:
#
# 1. Bodies must be JSON. Cross-origin JSON triggers CORS
#    preflight (not allowed by app).
# 2. If the browser sends Origin, it must be the app's.
module CsrfGuard
  extend ActiveSupport::Concern
  # Declared, not assumed from the including controller.
  include ErrorRendering
  include ActionLogging

  SAFE_METHODS = %w[GET HEAD OPTIONS].freeze
  BODY_METHODS = %w[POST PUT PATCH].freeze

  included do
    before_action :verify_same_origin
    before_action :verify_json_body
  end

  private

  def verify_same_origin
    return if SAFE_METHODS.include?(request.method)

    origin = request.headers["Origin"]
    # Absent for non-browser clients (curl), which carry no ambient cookies to abuse.
    return if origin.blank? || origin == request.base_url

    log_event(:warn, "cross-origin request rejected", origin:, path: request.path)
    render_error(:cross_origin_request, "Cross-origin requests are not allowed", status: :forbidden)
  end

  def verify_json_body
    return unless BODY_METHODS.include?(request.method)
    return if request.media_type == "application/json"

    render_error(:unsupported_media_type, "Request body must be application/json", status: :unsupported_media_type)
  end
end

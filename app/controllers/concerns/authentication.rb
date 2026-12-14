# Cookie-based session authentication, modelled on Rails 8's generator but
# for Account and a JSON API.
#
# The signed cookie stores only the Session id; the row is the source of
# truth, so deleting it (logout) revokes access immediately.
module Authentication
  extend ActiveSupport::Concern
  # Declared, not assumed from the including controller.
  include ErrorRendering
  include ActionLogging

  COOKIE = :session_id

  included do
    before_action :require_authentication
  end

  class_methods do
    def allow_unauthenticated_access(**)
      skip_before_action(:require_authentication, **)
    end
  end

  private

  def require_authentication
    return if resume_session

    render_error(:unauthenticated, "Authentication required", status: :unauthorized)
  end

  def resume_session
    Current.session ||= session_from_cookie
  end

  def session_from_cookie
    # Signed: a forged or edited value reads as nil.
    id = cookies.signed[COOKIE]
    id && Session.active.find_by(id:)
  end

  def start_new_session_for(account)
    session = Session.start_for(account, ip_address: request.remote_ip, user_agent: request.user_agent)
    Current.session = session
    cookies.signed[COOKIE] = {
      value: session.id,
      expires: session.expires_at,
      httponly: true,             # unreadable from JS, so XSS can't steal it
      same_site: :strict,         # never sent on cross-site requests (first CSRF layer)
      secure: Rails.env.production?
    }
    session
  end

  def terminate_session
    Current.session&.destroy
    Current.session = nil
    cookies.delete(COOKIE)
  end
end

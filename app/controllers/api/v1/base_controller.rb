module Api
  module V1
    # Everything under /api/v1: authenticated, CSRF-guarded JSON by default.
    class BaseController < ApplicationController
      include ActionController::Cookies # API mode omits it; the session cookie needs it
      include ErrorRendering
      # Order matters: reject forged cross-site requests before looking at credentials.
      include CsrfGuard
      include Authentication
    end
  end
end

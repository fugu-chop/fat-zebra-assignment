module ErrorRendering
  extend ActiveSupport::Concern

  private

  def render_error(code, message, status:, details: {})
    render json: { error: { code: code.to_s, message:, details: } }, status:
  end
end

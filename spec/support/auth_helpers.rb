# Request-spec helpers. The integration session keeps cookies between
# requests, so after sign_in_as, the session cookie persists.
module AuthHelpers
  def sign_in_as(account, password: "correct horse battery")
    post "/api/v1/session", params: { email_address: account.email_address, password: }, as: :json
    expect(response).to have_http_status(:created), "sign in failed: #{response.body}"
  end

  def json = JSON.parse(response.body)
end

RSpec.configure do |config|
  config.include AuthHelpers, type: :request
end

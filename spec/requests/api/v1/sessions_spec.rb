require "rails_helper"

RSpec.describe "API v1 session (login/logout)", type: :request do
  let!(:account) { create(:account, :admin, email_address: "ada@example.com") }

  describe "POST /api/v1/session" do
    it "logs in, returns the account and sets an httpOnly, SameSite=Strict session cookie" do
      sign_in_as(account)

      expect(json).to eq("data" => { "id" => account.id, "email_address" => "ada@example.com", "role" => "admin" })
      cookie = response.headers["set-cookie"]
      expect(cookie).to include("#{Authentication::COOKIE}=").and include("httponly").and match(/samesite=strict/i)
    end

    it "does not reveal the password digest" do
      sign_in_as(account)

      expect(response.body).not_to include("password")
    end

    it "rejects a wrong password with 401 and a generic message" do
      post "/api/v1/session", params: { email_address: "ada@example.com", password: "wrong" }, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(json["error"]).to include("code" => "invalid_credentials", "message" => "Invalid email or password")
      expect(response.headers["set-cookie"]).to be_nil
    end

    it "gives the same answer for an unknown email, so accounts can't be enumerated" do
      post "/api/v1/session", params: { email_address: "nobody@example.com", password: "wrong" }, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(json["error"]["code"]).to eq("invalid_credentials")
    end

    it "logs the failed attempt with the controller action and client IP" do
      allow(Rails.logger).to receive(:info)

      post "/api/v1/session", params: { email_address: "ada@example.com", password: "wrong" }, as: :json

      expect(Rails.logger).to have_received(:info)
        .with("Api::V1::SessionsController#create invalid credentials ip=127.0.0.1")
    end

    it "treats missing credentials as invalid credentials" do
      post "/api/v1/session", params: {}, as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it "rate limits repeated attempts from one client" do
      10.times { post "/api/v1/session", params: { email_address: "ada@example.com", password: "wrong" }, as: :json }

      post "/api/v1/session", params: { email_address: "ada@example.com", password: "wrong" }, as: :json

      expect(response).to have_http_status(:too_many_requests)
      expect(json["error"]["code"]).to eq("rate_limited")
    end
  end

  describe "GET /api/v1/session" do
    it "returns the current account when logged in" do
      sign_in_as(account)

      get "/api/v1/session"

      expect(response).to have_http_status(:ok)
      expect(json["data"]["email_address"]).to eq("ada@example.com")
    end

    it "returns 401 when not logged in" do
      get "/api/v1/session"

      expect(response).to have_http_status(:unauthorized)
      expect(json["error"]["code"]).to eq("unauthenticated")
    end

    it "returns 401 once the session has expired" do
      sign_in_as(account)

      travel(Session::TTL + 1.minute) { get "/api/v1/session" }

      expect(response).to have_http_status(:unauthorized)
    end

    it "ignores a tampered cookie" do
      sign_in_as(account)
      cookies[Authentication::COOKIE] = "1--forged"

      get "/api/v1/session"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "DELETE /api/v1/session" do
    it "logs out: deletes the session row so the old cookie stops working" do
      sign_in_as(account)
      old_cookie = cookies[Authentication::COOKIE]

      expect { delete "/api/v1/session", as: :json }.to change(Session, :count).by(-1)
      expect(response).to have_http_status(:no_content)

      cookies[Authentication::COOKIE] = old_cookie # replaying a stolen copy of the cookie
      get "/api/v1/session"
      expect(response).to have_http_status(:unauthorized)
    end

    it "returns 401 when not logged in" do
      delete "/api/v1/session", as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "CSRF protection on state-changing requests" do
    it "rejects a cross-origin request with 403" do
      post "/api/v1/session",
        params: { email_address: "ada@example.com", password: "correct horse battery" },
        headers: { "Origin" => "https://evil.example" }, as: :json

      expect(response).to have_http_status(:forbidden)
      expect(json["error"]["code"]).to eq("cross_origin_request")
    end

    it "logs the rejected origin with the controller action it targeted" do
      allow(Rails.logger).to receive(:warn)

      post "/api/v1/session", params: {}, headers: { "Origin" => "https://evil.example" }, as: :json

      expect(Rails.logger).to have_received(:warn)
        .with("Api::V1::SessionsController#create cross-origin request rejected origin=https://evil.example path=/api/v1/session")
    end

    it "allows a same-origin request" do
      post "/api/v1/session",
        params: { email_address: "ada@example.com", password: "correct horse battery" },
        headers: { "Origin" => "http://www.example.com" }, as: :json

      expect(response).to have_http_status(:created)
    end

    it "rejects non-JSON bodies (what a cross-site HTML form would send) with 415" do
      post "/api/v1/session", params: { email_address: "ada@example.com", password: "correct horse battery" }

      expect(response).to have_http_status(:unsupported_media_type)
      expect(json["error"]["code"]).to eq("unsupported_media_type")
    end
  end
end

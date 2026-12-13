require "rails_helper"

RSpec.describe "API v1 users", type: :request do
  let(:admin) { create(:account, :admin) }
  let(:viewer) { create(:account) }
  let(:valid_user) { { first_name: "Ada", last_name: "Lovelace", date_of_birth: "1815-12-10" } }

  describe "authentication" do
    it "returns 401 on every route without a session" do
      user = create(:user)

      get "/api/v1/users"
      expect(response).to have_http_status(:unauthorized)
      post "/api/v1/users", params: { user: valid_user }, as: :json
      expect(response).to have_http_status(:unauthorized)
      patch "/api/v1/users/#{user.id}", params: { user: { last_name: "X" } }, as: :json
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /api/v1/users" do
    before { sign_in_as(viewer) }

    it "lists users with ISO 8601 dates and paging metadata" do
      user = create(:user, first_name: "Ada", last_name: "Lovelace", date_of_birth: Date.new(1815, 12, 10))

      get "/api/v1/users"

      expect(response).to have_http_status(:ok)
      expect(json["data"]).to contain_exactly(
        hash_including("id" => user.id, "first_name" => "Ada", "last_name" => "Lovelace", "date_of_birth" => "1815-12-10")
      )
      expect(json["meta"]).to eq("page" => 1, "per_page" => 25, "total" => 1)
    end

    it "pages with page and per_page query params" do
      %w[Adams Brown Clark Davis Evans].each { |name| create(:user, last_name: name) }

      get "/api/v1/users", params: { page: 2, per_page: 2 }

      expect(json["data"].map { |u| u["last_name"] }).to eq(%w[Clark Davis])
      expect(json["meta"]).to eq("page" => 2, "per_page" => 2, "total" => 5)
    end

    it "serialises timestamps but nothing else beyond the allow-list" do
      create(:user)

      get "/api/v1/users"

      expect(json["data"].first.keys).to contain_exactly(
        "id", "first_name", "last_name", "date_of_birth", "created_at", "updated_at"
      )
    end
  end

  describe "POST /api/v1/users" do
    it "creates a user as admin" do
      sign_in_as(admin)

      expect { post "/api/v1/users", params: { user: valid_user }, as: :json }.to change(User, :count).by(1)
      expect(response).to have_http_status(:created)
      expect(json["data"]).to include("id" => User.last.id, "first_name" => "Ada", "date_of_birth" => "1815-12-10")
    end

    it "forbids viewers with 403 and creates nothing" do
      sign_in_as(viewer)

      expect { post "/api/v1/users", params: { user: valid_user }, as: :json }.not_to change(User, :count)
      expect(response).to have_http_status(:forbidden)
      expect(json["error"]["code"]).to eq("forbidden")
    end

    it "returns 422 with per-field details for invalid input" do
      sign_in_as(admin)

      post "/api/v1/users", params: { user: valid_user.merge(first_name: "", date_of_birth: "2999-01-01") }, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]).to include("code" => "validation_failed", "message" => "Validation failed")
      expect(json["error"]["details"]).to eq(
        "first_name" => [ "can't be blank" ], "date_of_birth" => [ "must be in the past" ]
      )
    end

    it "returns 400 when the user object is missing" do
      sign_in_as(admin)

      post "/api/v1/users", params: { something: "else" }, as: :json

      expect(response).to have_http_status(:bad_request)
      expect(json["error"]["code"]).to eq("bad_request")
    end

    it "returns 400 for malformed JSON" do
      sign_in_as(admin)

      post "/api/v1/users", params: '{"user": {', headers: { "Content-Type" => "application/json" }

      expect(response).to have_http_status(:bad_request)
      expect(json["error"]["code"]).to eq("bad_request")
    end
  end

  describe "PATCH /api/v1/users/:id" do
    let!(:user) { create(:user, first_name: "Ada", last_name: "Lovelace") }

    it "partially updates a user as admin" do
      sign_in_as(admin)

      patch "/api/v1/users/#{user.id}", params: { user: { last_name: "King" } }, as: :json

      expect(response).to have_http_status(:ok)
      expect(json["data"]).to include("id" => user.id, "first_name" => "Ada", "last_name" => "King")
      expect(user.reload.last_name).to eq("King")
    end

    it "forbids viewers with 403, before revealing whether the user exists" do
      sign_in_as(viewer)

      patch "/api/v1/users/#{user.id}", params: { user: { last_name: "King" } }, as: :json
      expect(response).to have_http_status(:forbidden)
      patch "/api/v1/users/999999", params: { user: { last_name: "King" } }, as: :json
      expect(response).to have_http_status(:forbidden)
      expect(user.reload.last_name).to eq("Lovelace")
    end

    it "returns 404 for an unknown or non-numeric id" do
      sign_in_as(admin)

      %w[999999 abc 12abc 0x1A].each do |id|
        patch "/api/v1/users/#{id}", params: { user: { last_name: "King" } }, as: :json
        expect(response).to have_http_status(:not_found), "id #{id.inspect} gave #{response.status}"
      end
      expect(json["error"]["code"]).to eq("not_found")
    end

    it "returns 422 for invalid input and leaves the user unchanged" do
      sign_in_as(admin)

      patch "/api/v1/users/#{user.id}", params: { user: { date_of_birth: "1815-02-30" } }, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(json["error"]["details"]).to have_key("date_of_birth")
      expect(user.reload.date_of_birth).to eq(Date.new(1990, 1, 1))
    end
  end

  describe "unexpected errors" do
    it "returns a generic 500 body and logs the error with context" do
      sign_in_as(viewer)
      broken = instance_double(People::Repository, count: 0)
      allow(broken).to receive(:list).and_raise(RuntimeError, "db exploded")
      allow(People::Repository).to receive(:new).and_return(broken)
      allow(Rails.logger).to receive(:error)

      get "/api/v1/users"

      expect(response).to have_http_status(:internal_server_error)
      expect(json["error"]).to eq("code" => "internal_error", "message" => "Something went wrong", "details" => {})
      expect(Rails.logger).to have_received(:error).with(/Api::V1::UsersController#index RuntimeError: db exploded/)
    end
  end
end

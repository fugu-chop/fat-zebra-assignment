require "rails_helper"

RSpec.describe UsersApi::Application do
  let(:config) { Rails.application.config }

  it "tags every request log line with the request id" do
    expect(config.log_tags).to eq([ :request_id ])
  end

  it "re-adds cookie middleware that --api mode strips (needed for session login)" do
    expect(Rails.application.middleware).to include(ActionDispatch::Cookies)
  end

  describe "log parameter filtering" do
    subject(:filtered) { ActiveSupport::ParameterFilter.new(config.filter_parameters).filter(params) }

    let(:params) do
      {
        "email_address" => "admin@example.com",
        "password" => "secret",
        "user" => { "first_name" => "Ada", "date_of_birth" => "1815-12-10" }
      }
    end

    # Date of birth is PII: it must never reach the request log.
    it "filters date_of_birth, including when nested under user" do
      expect(filtered.dig("user", "date_of_birth")).to eq("[FILTERED]")
    end

    it "still filters credentials" do
      expect(filtered.values_at("email_address", "password")).to all(eq("[FILTERED]"))
    end
  end

  it "autoloads the domain layer from app/domain" do
    expect(ActiveSupport::Dependencies.autoload_paths).to include(Rails.root.join("app/domain").to_s)
  end
end

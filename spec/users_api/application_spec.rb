require "rails_helper"

# Guards the Phase 0 wiring later phases depend on.
RSpec.describe UsersApi::Application do
  let(:config) { Rails.application.config }

  it "logs as JSON via Logging::JsonLogFormatter" do
    expect(config.log_formatter).to be_a(Logging::JsonLogFormatter)
  end

  it "tags every request log line with the request id" do
    expect(config.log_tags).to eq([ :request_id ])
  end

  it "re-adds cookie middleware that --api mode strips (needed for session login)" do
    expect(Rails.application.middleware).to include(ActionDispatch::Cookies)
  end

  it "autoloads the domain layer from app/domain" do
    expect(ActiveSupport::Dependencies.autoload_paths).to include(Rails.root.join("app/domain").to_s)
  end
end

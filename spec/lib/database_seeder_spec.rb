require "rails_helper"

RSpec.describe DatabaseSeeder do
  let(:io) { StringIO.new }
  let(:env) { {} }
  let(:rails_env) { "development" }

  def seed = described_class.new(env:, rails_env: ActiveSupport::EnvironmentInquirer.new(rails_env), io:).call

  describe "accounts" do
    let(:env) { { "SEED_ADMIN_PASSWORD" => "admin-from-env", "SEED_VIEWER_PASSWORD" => "viewer-from-env" } }

    it "creates an admin and a viewer with passwords from the environment" do
      seed

      expect(Account.authenticate_by(email_address: "admin@example.com", password: "admin-from-env")).to be_admin
      expect(Account.authenticate_by(email_address: "viewer@example.com", password: "viewer-from-env")).to be_viewer
    end

    it "never prints passwords" do
      seed

      expect(io.string).not_to include("from-env")
    end
  end

  context "when passwords are not set outside production" do
    it "falls back to the documented development defaults" do
      seed

      expect(Account.authenticate_by(email_address: "admin@example.com", password: "admin-pass-123")).to be_present
      expect(Account.authenticate_by(email_address: "viewer@example.com", password: "viewer-pass-123")).to be_present
    end
  end

  context "when passwords are not set in production" do
    let(:rails_env) { "production" }
    let(:env) { { "SEED_ADMIN_PASSWORD" => "admin-from-env" } }

    it "refuses, naming the missing variable, before creating anything" do
      expect { seed }.to raise_error(DatabaseSeeder::MissingPasswordError, /SEED_VIEWER_PASSWORD/)
      expect(Account.count).to eq(0)
    end
  end

  describe "idempotency" do
    it "leaves the same rows when run twice" do
      seed

      expect { seed }.not_to(change { [ Account.count, User.count ] })
    end

    it "does not overwrite a password that was changed after seeding" do
      seed
      Account.find_by(email_address: "admin@example.com").update!(password: "rotated-password")

      seed

      expect(Account.authenticate_by(email_address: "admin@example.com", password: "rotated-password")).to be_present
    end
  end

  describe "sample users" do
    it "adds valid sample users to an empty development database" do
      seed

      expect(User.count).to eq(DatabaseSeeder::SAMPLE_USERS.size)
      expect(User.pluck(:last_name)).to include("Lovelace", "Hopper")
    end

    it "leaves existing users alone" do
      create(:user)

      seed

      expect(User.count).to eq(1)
    end

    context "when in production" do
      let(:rails_env) { "production" }
      let(:env) { { "SEED_ADMIN_PASSWORD" => "a-strong-one", "SEED_VIEWER_PASSWORD" => "another-one" } }

      it "adds none" do
        seed

        expect(User.count).to eq(0)
      end
    end
  end

  it "is what db/seeds.rb runs and that is idempotent" do
    expect { 2.times { Rails.application.load_seed } }.to output(/created account admin@example.com/).to_stdout

    expect([ Account.count, User.count ]).to eq([ 2, DatabaseSeeder::SAMPLE_USERS.size ])
  end
end

require "rails_helper"

RSpec.describe Account do
  it "normalises email addresses so login is case- and whitespace-insensitive" do
    account = create(:account, email_address: "  Ada@Example.COM ")

    expect(account.email_address).to eq("ada@example.com")
  end

  it "defaults to the least-privileged role" do
    expect(described_class.new.role).to eq("viewer")
  end

  it "rejects unknown roles" do
    expect { build(:account, role: "superuser") }.to raise_error(ArgumentError)
  end

  it "enforces unique email addresses in the database" do
    create(:account, email_address: "ada@example.com")

    expect { create(:account, email_address: "ADA@example.com") }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  describe ".authenticate_by" do
    let!(:account) { create(:account, email_address: "ada@example.com", password: "s3cret-pass") }

    it "returns the account for correct credentials, matching email loosely" do
      expect(described_class.authenticate_by(email_address: " ADA@example.com", password: "s3cret-pass")).to eq(account)
    end

    it "returns nil for a wrong password or unknown email" do
      expect(described_class.authenticate_by(email_address: "ada@example.com", password: "nope")).to be_nil
      expect(described_class.authenticate_by(email_address: "who@example.com", password: "s3cret-pass")).to be_nil
    end
  end

  it "destroys its sessions with it" do
    account = create(:account)
    account.sessions.create!(expires_at: 1.hour.from_now)

    expect { account.destroy }.to change(Session, :count).by(-1)
  end
end

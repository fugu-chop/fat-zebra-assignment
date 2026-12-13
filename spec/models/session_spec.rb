require "rails_helper"

RSpec.describe Session do
  let(:account) { create(:account) }

  describe ".active" do
    it "includes unexpired sessions and excludes expired ones" do
      live = account.sessions.create!(expires_at: 1.minute.from_now)
      account.sessions.create!(expires_at: 1.minute.ago)

      expect(described_class.active).to contain_exactly(live)
    end
  end

  describe ".start_for" do
    it "creates a session expiring after the TTL, recording client details" do
      freeze_time do
        session = described_class.start_for(account, ip_address: "203.0.113.7", user_agent: "rspec")

        expect(session).to be_persisted
        expect(session).to have_attributes(
          account:, ip_address: "203.0.113.7", user_agent: "rspec", expires_at: Session::TTL.from_now
        )
      end
    end
  end
end

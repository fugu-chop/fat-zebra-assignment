require "rails_helper"

RSpec.describe Authentication do
  it_behaves_like "a self-contained controller concern"

  describe ".cookie_name" do
    # __Host- makes the browser refuse a session cookie planted by a sibling
    # subdomain (Domain= attribute), which SameSite alone does not prevent.
    it "uses the __Host- prefix when the cookie is Secure" do
      expect(described_class.cookie_name(secure: true)).to eq("__Host-session_id")
    end

    # Browsers reject __Host- cookies without Secure, so plain-http dev/test
    # must use the bare name or login would silently stop working.
    it "uses the bare name when the cookie is not Secure" do
      expect(described_class.cookie_name(secure: false)).to eq("session_id")
    end
  end

  it "names the cookie consistently with whether it is Secure" do
    expect(described_class::COOKIE).to eq(described_class.cookie_name(secure: described_class::SECURE))
  end
end

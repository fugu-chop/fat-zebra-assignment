require "domain_helper"

RSpec.describe Shared::Result do
  describe ".success" do
    subject(:result) { described_class.success(:value) }

    it { is_expected.to be_success }
    it { is_expected.not_to be_failure }
    it { is_expected.to have_attributes(value: :value, code: nil, errors: {}) }
  end

  describe ".failure" do
    subject(:result) { described_class.failure(:validation_failed, { name: [ "can't be blank" ] }) }

    it { is_expected.to be_failure }
    it { is_expected.not_to be_success }

    it "carries a machine-readable code and field errors" do
      expect(result).to have_attributes(
        value: nil, code: :validation_failed, errors: { name: [ "can't be blank" ] }
      )
    end
  end

  it "is immutable" do
    expect(described_class.success(1)).to be_frozen
  end
end

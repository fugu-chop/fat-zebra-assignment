require "domain_helper"

RSpec.describe People::Update do
  subject(:service) { described_class.new(repository:) }

  let(:repository) { FakeUserRepository.new }
  let!(:existing) do
    repository.create(first_name: "Ada", last_name: "Lovelace", date_of_birth: Date.new(1815, 12, 10))
  end

  it "applies a partial update" do
    result = service.call(existing.id, last_name: "King")

    expect(result).to be_success
    expect(result.value).to have_attributes(first_name: "Ada", last_name: "King")
    expect(repository.find(existing.id).last_name).to eq("King")
  end

  it "fails with not_found for an unknown id, even if the input is also invalid" do
    result = service.call(-1, first_name: "")

    expect(result.code).to eq(:not_found)
  end

  it "accepts a numeric string id, as it arrives from the URL" do
    expect(service.call(existing.id.to_s, last_name: "King")).to be_success
  end

  # Ids come straight from the URL; anything but digits can't name a user.
  [ "abc", "12abc", "0x1A", "-1", "", nil ].each do |raw_id|
    it "fails with not_found for the malformed id #{raw_id.inspect}" do
      expect(service.call(raw_id, last_name: "King").code).to eq(:not_found)
    end
  end

  it "fails with field errors and leaves the user unchanged" do
    result = service.call(existing.id, date_of_birth: "nope")

    expect(result.code).to eq(:validation_failed)
    expect(result.errors).to have_key(:date_of_birth)
    expect(repository.find(existing.id)).to eq(existing)
  end

  it "rejects an empty change set" do
    expect(service.call(existing.id, {}).errors).to have_key(:base)
  end
end

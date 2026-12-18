require "domain_helper"

RSpec.describe People::Create do
  subject(:service) { described_class.new(repository:) }

  # Fake repository to avoid coupling with ActiveRecord.
  let(:repository) { FakeUserRepository.new }

  it "persists a valid user and returns it" do
    result = service.call(first_name: "Ada", last_name: "Lovelace", date_of_birth: "1815-12-10")

    expect(result).to be_success
    expect(result.value).to have_attributes(first_name: "Ada", date_of_birth: Date.new(1815, 12, 10))
    expect(repository.all).to contain_exactly(result.value)
  end

  it "fails with field errors and persists nothing" do
    result = service.call(first_name: "", last_name: "L", date_of_birth: "2999-01-01")

    expect(result).to be_failure
    expect(result.code).to eq(:validation_failed)
    expect(result.errors.keys).to contain_exactly(:first_name, :date_of_birth)
    expect(repository.all).to be_empty
  end
end

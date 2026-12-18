require "domain_helper"

RSpec.describe FakeUserRepository do
  it_behaves_like "a user repository" do
    let(:repository) { described_class.new }
  end
end

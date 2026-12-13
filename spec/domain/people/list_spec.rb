require "domain_helper"

RSpec.describe People::List do
  subject(:service) { described_class.new(repository:) }

  let(:repository) { FakeUserRepository.new }

  before do
    30.times { |i| repository.create(first_name: "F#{i}", last_name: format("L%02d", i), date_of_birth: Date.new(1990, 1, 1)) }
  end

  it "returns the first page with defaults" do
    page = service.call.value

    expect(page).to have_attributes(page: 1, per_page: 25, total: 30)
    expect(page.items.size).to eq(25)
    expect(page.items.first.last_name).to eq("L00")
  end

  it "returns the requested page" do
    page = service.call(page: 2, per_page: 10).value

    expect(page.items.map(&:last_name)).to eq((10..19).map { |i| format("L%02d", i) })
  end

  it "accepts numeric strings, as query params arrive" do
    expect(service.call(page: "3", per_page: "10").value.items.size).to eq(10)
  end

  it "returns an empty page past the end, with the true total" do
    page = service.call(page: 99).value

    expect(page.items).to be_empty
    expect(page.total).to eq(30)
  end

  it "caps per_page at 100" do
    expect(service.call(per_page: 1_000).value.per_page).to eq(100)
  end

  it "falls back to defaults for invalid paging input" do
    expect(service.call(page: "abc", per_page: 0).value).to have_attributes(page: 1, per_page: 25)
    expect(service.call(page: -5, per_page: "x").value).to have_attributes(page: 1, per_page: 25)
  end
end

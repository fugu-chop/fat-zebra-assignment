require "domain_helper"

RSpec.describe People::Contract do
  # Inject time as a dependency.
  let(:today) { Date.new(2026, 12, 14) }
  let(:valid) { { first_name: "Ada", last_name: "Lovelace", date_of_birth: "1815-12-10" } }

  def build(attrs, partial: false) = described_class.new(attrs, partial:, today:)
  def errors_for(attrs, partial: false) = build(attrs, partial:).tap(&:valid?).errors

  describe "full validation (create)" do
    it "accepts valid attributes and normalises them" do
      contract = build(valid.merge(first_name: "  Ada "))

      expect(contract).to be_valid
      expect(contract.to_h).to eq(first_name: "Ada", last_name: "Lovelace", date_of_birth: Date.new(1815, 12, 10))
    end

    %i[first_name last_name date_of_birth].each do |field|
      it "requires #{field}" do
        contract = build(valid.except(field))

        expect(contract).not_to be_valid
        expect(contract.errors[field]).to include("can't be blank")
      end
    end

    it "treats whitespace-only names as blank" do
      expect(errors_for(valid.merge(last_name: "   "))[:last_name]).to include("can't be blank")
    end

    it "allows names up to 100 characters and rejects longer ones" do
      expect(build(valid.merge(first_name: "a" * 100))).to be_valid
      expect(errors_for(valid.merge(first_name: "a" * 101))[:first_name])
        .to include("is too long (maximum is 100 characters)")
    end

    [ "10/12/1815", "1815-13-01", "1815-02-30", "not a date", "18151210", 1815 ].each do |bad|
      it "rejects malformed date of birth #{bad.inspect}" do
        expect(errors_for(valid.merge(date_of_birth: bad))[:date_of_birth])
          .to eq([ "must be a valid date in YYYY-MM-DD format" ])
      end
    end

    it "requires date of birth to be in the past" do
      expect(build(valid.merge(date_of_birth: "2026-12-13"))).to be_valid
      expect(errors_for(valid.merge(date_of_birth: "2026-12-14"))[:date_of_birth]).to eq([ "must be in the past" ])
      expect(errors_for(valid.merge(date_of_birth: "2999-01-01"))[:date_of_birth]).to eq([ "must be in the past" ])
    end

    it "accepts Date objects and string keys" do
      contract = build({ "first_name" => "Ada", "last_name" => "Lovelace", "date_of_birth" => Date.new(1815, 12, 10) })

      expect(contract).to be_valid
    end

    it "drops attributes it does not own" do
      expect(build(valid.merge(id: 99, admin: true)).to_h.keys).to contain_exactly(:first_name, :last_name, :date_of_birth)
    end
  end

  describe "partial validation (update)" do
    it "validates and returns only the attributes provided" do
      contract = build({ last_name: "Byron" }, partial: true)

      expect(contract).to be_valid
      expect(contract.to_h).to eq(last_name: "Byron")
    end

    it "still rejects invalid provided attributes" do
      expect(errors_for({ first_name: "" }, partial: true)[:first_name]).to include("can't be blank")
    end

    it "rejects an empty change set" do
      expect(errors_for({}, partial: true)[:base]).to eq([ "must include at least one attribute to update" ])
    end
  end

  it "refuses to_h while invalid, so unvalidated data cannot reach persistence" do
    expect { build({}).to_h }.to raise_error(People::Contract::InvalidError)
  end
end

# Infrastructure adapter: requires database via rails_helper (not domain_helper).
require "rails_helper"

RSpec.describe People::Repository do
  subject(:repository) { described_class.new }

  it_behaves_like "a user repository"

  it "persists to the users table" do
    expect { repository.create(first_name: "Ada", last_name: "Lovelace", date_of_birth: Date.new(1815, 12, 10)) }
      .to change(User, :count).by(1)
  end

  describe "database constraints (if the contract is bypassed)" do
    it "rejects a missing name" do
      expect { repository.create(first_name: nil, last_name: "L", date_of_birth: Date.new(1990, 1, 1)) }
        .to raise_error(ActiveRecord::NotNullViolation)
    end

    it "rejects names longer than 100 characters" do
      expect { repository.create(first_name: "a" * 101, last_name: "L", date_of_birth: Date.new(1990, 1, 1)) }
        .to raise_error(ActiveRecord::ValueTooLong)
    end
  end
end

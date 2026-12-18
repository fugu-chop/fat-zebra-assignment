# Contract behaviour for a UserRepository.
# Including spec must define `repository`.
RSpec.shared_examples "a user repository" do
  let(:ada) { { first_name: "Ada", last_name: "Lovelace", date_of_birth: Date.new(1815, 12, 10) } }

  describe "#create" do
    it "returns a persisted People::User entity" do
      user = repository.create(ada)

      expect(user).to be_a(People::User)
      expect(user).to have_attributes(ada.merge(id: kind_of(Integer)))
      expect(user.created_at).to be_present
      expect(user.updated_at).to be_present
    end
  end

  describe "#find" do
    it "returns the entity for a known id" do
      created = repository.create(ada)

      expect(repository.find(created.id)).to eq(created)
    end

    it "returns nil for an unknown id" do
      expect(repository.find(-1)).to be_nil
    end
  end

  describe "#update" do
    it "changes only the given attributes and returns the updated entity" do
      created = repository.create(ada)

      updated = repository.update(created.id, last_name: "King")

      expect(updated).to have_attributes(id: created.id, first_name: "Ada", last_name: "King")
      expect(repository.find(created.id)).to eq(updated)
    end

    it "returns nil for an unknown id" do
      expect(repository.update(-1, last_name: "King")).to be_nil
    end
  end

  describe "#list and #count" do
    before do
      [ %w[Grace Hopper], %w[Alan Turing], %w[Ada Lovelace], %w[Augusta Lovelace] ].each do |first, last|
        repository.create(first_name: first, last_name: last, date_of_birth: Date.new(1900, 1, 1))
      end
    end

    it "orders by last name, then first name" do
      names = repository.list(limit: 10, offset: 0).map { |u| "#{u.first_name} #{u.last_name}" }

      expect(names).to eq([ "Grace Hopper", "Ada Lovelace", "Augusta Lovelace", "Alan Turing" ])
    end

    it "ignores case when ordering, so names like 'de Gaulle' sort naturally" do
      repository.create(first_name: "Charles", last_name: "de Gaulle", date_of_birth: Date.new(1890, 11, 22))

      expect(repository.list(limit: 10, offset: 0).map(&:last_name))
        .to eq(%w[de\ Gaulle Hopper Lovelace Lovelace Turing])
    end

    it "applies limit and offset" do
      expect(repository.list(limit: 2, offset: 1).map(&:first_name)).to eq(%w[Ada Augusta])
    end

    it "counts every user regardless of paging" do
      expect(repository.count).to eq(4)
    end
  end
end

module People
  # ActiveRecord-backed implementation of the People user repository.
  #
  # Infrastructure adapter in DDD parlance. Returns People::User entities
  # so persistence details don't leak.
  # Contract: spec/support/shared_examples/user_repository.rb.
  class Repository
    ORDER = Arel.sql("lower(last_name), lower(first_name), id")

    def initialize(model: ::User)
      @model = model
    end

    def create(attrs)
      to_entity(@model.create!(attrs))
    end

    def find(id)
      record = @model.find_by(id:)
      record && to_entity(record)
    end

    def update(id, attrs)
      record = @model.find_by(id:)
      return nil unless record

      record.update!(attrs)
      to_entity(record)
    end

    def list(limit:, offset:)
      @model.order(ORDER).limit(limit).offset(offset).map { |record| to_entity(record) }
    end

    def count = @model.count

    private

    def to_entity(record)
      People::User.new(**record.attributes.symbolize_keys.slice(*People::User.members))
    end
  end
end

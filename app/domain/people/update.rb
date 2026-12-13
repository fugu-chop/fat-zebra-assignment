module People
  # Application service: partially update a user.
  class Update
    def initialize(repository:, contract: Contract)
      @repository = repository
      @contract = contract
    end

    def call(id, attrs)
      return not_found unless @repository.find(id)

      form = @contract.new(attrs, partial: true)
      return Shared::Result.failure(:validation_failed, form.errors.to_hash) unless form.valid?

      updated = @repository.update(id, form.to_h)
      updated ? Shared::Result.success(updated) : not_found
    end

    private

    def not_found = Shared::Result.failure(:not_found)
  end
end

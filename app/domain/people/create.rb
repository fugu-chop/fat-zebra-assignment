module People
  # Application service: create a user.
  #
  # The repository is injected, allowing for in-memory fakes for unit tests.
  class Create
    def initialize(repository:, contract: Contract)
      @repository = repository
      @contract = contract
    end

    def call(attrs)
      form = @contract.new(attrs)
      return Shared::Result.failure(:validation_failed, form.errors.to_hash) unless form.valid?

      Shared::Result.success(@repository.create(form.to_h))
    end
  end
end

module People
  # Application service: partially update a user.
  class Update
    # Ids arrive raw from the URL. Strict digits only: Integer()/AR casting
    # would accept "12abc" or "0x1A" and update the wrong user.
    ID_FORMAT = /\A\d+\z/

    def initialize(repository:, contract: Contract)
      @repository = repository
      @contract = contract
    end

    # Checks existence before validating, so an unknown id is :not_found even when
    # the input is also invalid.
    def call(raw_id, attrs)
      id = parse_id(raw_id)
      return Shared::Result.not_found unless id && @repository.find(id)

      form = @contract.new(attrs, partial: true)
      return Shared::Result.invalid(form.errors) unless form.valid?

      updated = @repository.update(id, form.to_h)
      updated ? Shared::Result.success(updated) : Shared::Result.not_found
    end

    private

    def parse_id(raw_id)
      raw = raw_id.to_s
      raw.to_i if raw.match?(ID_FORMAT)
    end
  end
end

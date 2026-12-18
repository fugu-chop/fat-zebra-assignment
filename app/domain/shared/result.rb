module Shared
  # Outcome of an application service.
  #
  # Expected failures (bad input, missing record) are returned for callers
  # to handle. Exceptions are reserved for genuine application errors.
  Result = Data.define(:value, :code, :errors) do
    def self.success(value = nil) = new(value:, code: nil, errors: {})
    def self.failure(code, errors = {}) = new(value: nil, code:, errors:)
    # Named failures: the domain's vocabulary for the expected outcomes.
    # to_hash accepts ActiveModel::Errors as well as a plain Hash.
    def self.invalid(errors) = failure(:validation_failed, errors.to_hash)
    def self.not_found = failure(:not_found)

    def success? = code.nil?
    def failure? = !success?
  end
end

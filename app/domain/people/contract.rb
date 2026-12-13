module People
  # Validates and normalises user input before it reaches persistence.
  #
  # Note it's in the domain (not ActiveRecord model) so the rules are
  # testable without a database.
  #
  # partial: true (PATCH) validates only the attributes provided.
  class Contract
    include ActiveModel::Validations

    class InvalidError < StandardError; end

    FIELDS = %i[first_name last_name date_of_birth].freeze
    NAME_MAX_LENGTH = 100
    # Strict YYYY-MM-DD: one unambiguous wire format for clients.
    DATE_FORMAT = /\A\d{4}-\d{2}-\d{2}\z/

    validate :at_least_one_attribute, if: :partial?
    validate :names_present_and_bounded
    validate :date_of_birth_valid_and_past

    # today is injected so "in the past" is deterministic in tests.
    def initialize(attrs, partial: false, today: Date.current)
      @input = attrs.to_h.transform_keys(&:to_sym).slice(*FIELDS)
      @partial = partial
      @today = today
    end

    # Normalised attributes. Raises if invalid, so unchecked data can't leak through.
    def to_h
      raise InvalidError, "contract is invalid: #{errors.full_messages.join(', ')}" unless valid?

      @input.to_h { |key, _| [ key, normalised(key) ] }
    end

    # ActiveModel reads attribute values when building error messages.
    def read_attribute_for_validation(key) = @input[key]

    private

    def partial? = @partial

    # Full validation checks every field; partial checks only those sent.
    def checking?(field) = !partial? || @input.key?(field)

    def normalised(key)
      key == :date_of_birth ? parsed_date : @input[key].to_s.strip
    end

    def at_least_one_attribute
      errors.add(:base, "must include at least one attribute to update") if @input.empty?
    end

    def names_present_and_bounded
      %i[first_name last_name].each do |field|
        next unless checking?(field)

        value = @input[field].to_s.strip
        if value.empty?
          errors.add(field, :blank)
        elsif value.length > NAME_MAX_LENGTH
          errors.add(field, :too_long, count: NAME_MAX_LENGTH)
        end
      end
    end

    def date_of_birth_valid_and_past
      return unless checking?(:date_of_birth)

      raw = @input[:date_of_birth]
      return errors.add(:date_of_birth, :blank) if raw.blank?

      date = parsed_date
      return errors.add(:date_of_birth, "must be a valid date in YYYY-MM-DD format") unless date

      errors.add(:date_of_birth, "must be in the past") unless date < @today
    end

    # nil when unparseable; Date objects pass through (seeds, internal callers).
    def parsed_date
      raw = @input[:date_of_birth]
      return raw if raw.is_a?(Date)
      return nil unless raw.is_a?(String) && raw.match?(DATE_FORMAT)

      Date.iso8601(raw)
    rescue Date::Error
      nil # matches the format but isn't a real date, e.g. 1815-02-30
    end
  end
end

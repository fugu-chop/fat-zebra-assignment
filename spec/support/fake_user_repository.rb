# In-memory implementation of the People user repository port.
# Lets service specs run without a database. Verified against the shared
# "a user repository" examples in spec/fakes/fake_user_repository_spec.rb.
class FakeUserRepository
  def initialize
    @rows = {}
    @next_id = 1
  end

  def create(attrs)
    now = Time.current
    id = @next_id
    @next_id += 1
    @rows[id] = People::User.new(id:, **attrs, created_at: now, updated_at: now)
  end

  def find(id) = @rows[id]

  def update(id, attrs)
    return nil unless @rows.key?(id)

    @rows[id] = @rows[id].with(**attrs, updated_at: Time.current)
  end

  def list(limit:, offset:)
    @rows.values.sort_by { |u| [ u.last_name.downcase, u.first_name.downcase, u.id ] }.drop(offset).first(limit)
  end

  def count = @rows.size

  def all = @rows.values
end

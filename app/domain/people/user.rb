module People
  # Domain entity for the People bounded context.
  #
  # Deliberately decoupled from ActiveRecord model (::User).
  # Built by repository only.
  User = Data.define(:id, :first_name, :last_name, :date_of_birth, :created_at, :updated_at)
end

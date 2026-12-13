# Model for Identity & Access contexts (logins). 
# Deliberately separate from :: User which has no credentials.
class Account < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  # Use Strings for readability.
  enum :role, { admin: "admin", viewer: "viewer" }

  normalizes :email_address, with: ->(email) { email.strip.downcase }
end

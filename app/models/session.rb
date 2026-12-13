# Represents a logged-in browser. Cookie only holds the id.
class Session < ApplicationRecord
  TTL = 2.hours

  belongs_to :account

  scope :active, -> { where(expires_at: Time.current..) }

  def self.start_for(account, ip_address:, user_agent:)
    create!(account:, ip_address:, user_agent:, expires_at: TTL.from_now)
  end
end

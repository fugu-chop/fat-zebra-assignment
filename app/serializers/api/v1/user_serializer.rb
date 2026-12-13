module Api
  module V1
    # JSON shape of a People::User for API v1. Versioned with the API, so a
    # v2 can change the shape without touching the domain entity.
    module UserSerializer
      def self.call(user)
        {
          id: user.id,
          first_name: user.first_name,
          last_name: user.last_name,
          date_of_birth: user.date_of_birth.iso8601,
          created_at: user.created_at.utc.iso8601(3),
          updated_at: user.updated_at.utc.iso8601(3)
        }
      end
    end
  end
end

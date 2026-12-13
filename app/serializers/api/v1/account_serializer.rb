module Api
  module V1
    module AccountSerializer
      def self.call(account)
        { id: account.id, email_address: account.email_address, role: account.role }
      end
    end
  end
end

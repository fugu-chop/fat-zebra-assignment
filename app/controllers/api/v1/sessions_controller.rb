module Api
  module V1
    # Singular resource.
    class SessionsController < BaseController
      allow_unauthenticated_access only: :create

      # Credentials are top-level; don't wrap them under params[:session].
      wrap_parameters false

      # Throttle password guessing per client IP.
      rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
        Rails.logger.warn("SessionsController#create rate limited ip=#{request.remote_ip}")
        render_error(:rate_limited, "Too many login attempts, try again later", status: :too_many_requests)
      }

      def create
        # authenticate_by takes the same time whether or not the email exists (no user enumeration).
        # Always pass both keys as strings: it raises on a missing password key, and
        # a missing/odd-typed field should be "invalid credentials", not a 500.
        account = Account.authenticate_by(
          email_address: params[:email_address].to_s, password: params[:password].to_s
        )

        if account
          start_new_session_for(account)
          render json: { data: AccountSerializer.call(account) }, status: :created
        else
          Rails.logger.info("SessionsController#create invalid credentials ip=#{request.remote_ip}")
          render_error(:invalid_credentials, "Invalid email or password", status: :unauthorized)
        end
      end

      def show
        render json: { data: AccountSerializer.call(Current.account) }
      end

      def destroy
        terminate_session
        head :no_content
      end
    end
  end
end

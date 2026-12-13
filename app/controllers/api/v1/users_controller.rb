module Api
  module V1
    # Thin HTTP adapter: parse -> authorise -> call a People service -> render.
    # Business rules live in People::* and Access::UserPolicy, not here.
    class UsersController < BaseController
      # Each Result failure code maps to exactly one HTTP status.
      FAILURE_STATUS = { validation_failed: :unprocessable_content, not_found: :not_found }.freeze
      FAILURE_MESSAGE = { validation_failed: "Validation failed", not_found: "User not found" }.freeze
      # Strict: rejects "12abc" and "0x1A", which Integer()/AR casting would accept.
      ID_FORMAT = /\A\d+\z/

      before_action { authorize!(action_name) }

      def index
        page = People::List.new(repository:).call(page: params[:page], per_page: params[:per_page]).value

        render json: {
          data: page.items.map { |user| UserSerializer.call(user) },
          meta: { page: page.page, per_page: page.per_page, total: page.total }
        }
      end

      def create
        render_result(People::Create.new(repository:).call(user_params), success_status: :created)
      end

      def update
        id = params[:id].to_s.match?(ID_FORMAT) ? params[:id].to_i : nil
        return render_failure(Shared::Result.failure(:not_found)) unless id

        render_result(People::Update.new(repository:).call(id, user_params))
      end

      private

      # Runs before any lookup so a viewer can't enumerate IDs (403, not 404).
      def authorize!(action)
        return if Access::UserPolicy.new(Current.account).allowed?(action)

        render_error(:forbidden, "You are not allowed to #{action} users", status: :forbidden)
      end

      # The composition point for dependency injection: services get the real
      # ActiveRecord repository here, an in-memory fake in their unit specs.
      def repository = People::Repository.new

      # Shape-checked (Rails 8): a missing or non-hash `user` raises ParameterMissing -> 400.
      def user_params = params.expect(user: %i[first_name last_name date_of_birth])

      def render_result(result, success_status: :ok)
        return render_failure(result) if result.failure?

        render json: { data: UserSerializer.call(result.value) }, status: success_status
      end

      def render_failure(result)
        render_error(result.code, FAILURE_MESSAGE.fetch(result.code),
          status: FAILURE_STATUS.fetch(result.code), details: result.errors)
      end
    end
  end
end

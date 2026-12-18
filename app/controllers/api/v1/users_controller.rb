module Api
  module V1
    # Thin HTTP adapter: parse -> authorise -> call a People service -> render.
    # Business rules live in People::* and Access::UserPolicy, not here.
    class UsersController < BaseController
      # One entry per Result failure code, so status and message can't drift apart.
      FAILURES = {
        validation_failed: [ :unprocessable_content, "Validation failed" ],
        not_found: [ :not_found, "User not found" ]
      }.freeze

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
        render_result(People::Update.new(repository:).call(params[:id], user_params))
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
        status, message = FAILURES.fetch(result.code)
        render_error(result.code, message, status:, details: result.errors)
      end
    end
  end
end

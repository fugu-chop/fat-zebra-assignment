module Access
  # RBAC for `People` users. Referenced (but not calculated) by
  # controllers.
  #
  # DDD: lives in the Access context and depends on an actor's #role
  # (not on Account or ActiveRecord). Unit-testable in isolation.
  class UserPolicy
    PERMISSIONS = {
      index:  %w[admin viewer],
      create: %w[admin],
      update: %w[admin]
    }.freeze

    # actor: anything with #role (an Account), or nil when not logged in.
    def initialize(actor)
      @actor = actor
    end

    def allowed?(action)
      return false unless @actor

      PERMISSIONS.fetch(action.to_sym, []).include?(@actor.role.to_s)
    end
  end
end

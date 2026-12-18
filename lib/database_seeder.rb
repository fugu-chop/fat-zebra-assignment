# Seeds login accounts (there is no sign-up) and, in development, sample users.
#
# Idempotent: it only creates what's missing, so it is safe on every boot
# (bin/docker-entrypoint-dev runs it) and never resets a changed password.
#
# env, rails_env and io are injected so specs can drive production rules
# and capture output without touching the real process environment.
class DatabaseSeeder
  class MissingPasswordError < StandardError; end

  ACCOUNTS = [
    { email_address: "admin@example.com", role: "admin", env_var: "SEED_ADMIN_PASSWORD", dev_default: "admin-pass-123" },
    { email_address: "viewer@example.com", role: "viewer", env_var: "SEED_VIEWER_PASSWORD", dev_default: "viewer-pass-123" }
  ].freeze

  SAMPLE_USERS = [
    { first_name: "Ada", last_name: "Lovelace", date_of_birth: "1815-12-10" },
    { first_name: "Alan", last_name: "Turing", date_of_birth: "1912-06-23" },
    { first_name: "Grace", last_name: "Hopper", date_of_birth: "1906-12-09" },
    { first_name: "Katherine", last_name: "Johnson", date_of_birth: "1918-08-26" },
    { first_name: "Edsger", last_name: "Dijkstra", date_of_birth: "1930-05-11" }
  ].freeze

  def initialize(env: ENV, rails_env: Rails.env, io: $stdout, repository: People::Repository.new)
    @env = env
    @rails_env = rails_env
    @io = io
    @repository = repository
  end

  def call
    passwords = ACCOUNTS.to_h { |spec| [ spec[:email_address], password_for(spec) ] }

    ACCOUNTS.each { |spec| ensure_account(spec, passwords.fetch(spec[:email_address])) }
    seed_sample_users unless @rails_env.production?
  end

  private

  def password_for(spec)
    value = @env[spec[:env_var]]
    return value if value.present?

    if @rails_env.production?
      raise MissingPasswordError, "DatabaseSeeder: #{spec[:env_var]} must be set to seed #{spec[:email_address]} in production"
    end

    say "#{spec[:env_var]} not set, using the development default for #{spec[:email_address]}"
    spec[:dev_default]
  end

  def ensure_account(spec, password)
    account = Account.find_or_initialize_by(email_address: spec[:email_address])
    return say("account #{spec[:email_address]} exists, left unchanged") if account.persisted?

    account.update!(password:, role: spec[:role])
    say "created account #{spec[:email_address]} (#{spec[:role]})"
  end

  # Goes through People::Create to enforce rules
  def seed_sample_users
    return say("users exist, skipping sample users") if @repository.count.positive?

    SAMPLE_USERS.each do |attrs|
      result = People::Create.new(repository: @repository).call(attrs)
      raise "DatabaseSeeder: invalid sample user #{attrs.inspect}: #{result.errors}" if result.failure?
    end
    say "created #{SAMPLE_USERS.size} sample users"
  end

  def say(message) = @io.puts("[seeds] #{message}")
end

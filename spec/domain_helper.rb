# Helper for domain unit specs: loads app/domain with only what it depends on.
#
# No Rails app, no database, so these specs run in milliseconds without Docker.
# It also guards the boundary: if domain code starts relying on ActiveRecord or
# other Rails-only features, these specs fail to load.
#
# Use rails_helper instead for anything touching the DB, HTTP or Rails config.

require "active_support"
require "active_support/core_ext" # Date.current, Time.current, blank?
require "active_model"
require "zeitwerk"

# Rails is already booted when rails_helper loaded first in this run: its
# autoloader manages app/domain, so there is nothing to do.
unless defined?(Rails.application) && Rails.application
  loader = Zeitwerk::Loader.new
  loader.push_dir(File.expand_path("../app/domain", __dir__))
  loader.setup
  # Load everything now (Zeitwerk resolves inter-file order), then unregister.
  # In a full-suite run rails_helper boots Rails afterwards, and Rails' own
  # loader refuses a directory another registered loader still manages. With
  # every constant already defined, Rails' loader just skips them.
  loader.eager_load
  loader.unregister
end

# Same absolute paths rails_helper uses, so a mixed run never loads them twice.
require_relative "support/fake_user_repository"
require_relative "support/shared_examples/user_repository"

# Rate-limit counters live in Rails.cache; start every example with a clean slate.
RSpec.configure do |config|
  config.before { Rails.cache.clear }
end

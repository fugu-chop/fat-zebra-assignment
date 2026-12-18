# One log line format for controller events: "Class#action message key=value ...".
# The JSON log formatter adds the timestamp and request_id; this adds where it happened.
module ActionLogging
  extend ActiveSupport::Concern

  private

  def log_event(level, message, **context)
    pairs = context.map { |key, value| "#{key}=#{value}" }
    Rails.logger.public_send(level, [ "#{self.class.name}##{action_name}", message, *pairs ].join(" "))
  end
end

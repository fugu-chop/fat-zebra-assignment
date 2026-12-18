require "json"
require "logger"
require "active_support/tagged_logging"

module Logging
  # One JSON object per line, so logs are greppable and machine-parseable.
  #
  # Rails wraps the formatter with ActiveSupport::TaggedLogging, whose #call
  # prefixes "[tag] " onto the message. Including that module here puts it in
  # our ancestry, so Rails' later `formatter.extend(...)` is a no-op and *our*
  # #call runs: tags become JSON fields instead of message text.
  class JsonLogFormatter < ::Logger::Formatter
    include ActiveSupport::TaggedLogging::Formatter

    def call(severity, time, _progname, msg)
      entry = { time: time.utc.iso8601(3), level: severity }
      entry.merge!(tag_fields)
      entry.merge!(message_fields(msg))
      "#{JSON.generate(entry)}\n"
    end

    # Tags are emitted as JSON fields, so code that prefixes them onto the
    # message itself (e.g. ActionDispatch::DebugExceptions) must get nothing.
    def tags_text = ""

    private

    # By convention (config.log_tags = [:request_id]) the first tag is the request id.
    def tag_fields
      request_id, *rest = current_tags
      fields = {}
      fields[:request_id] = request_id if request_id
      fields[:tags] = rest if rest.any?
      fields
    end

    def message_fields(msg)
      case msg
      when Exception
        { message: msg.message, error_class: msg.class.name, backtrace: msg.backtrace || [] }
      when String
        { message: msg.strip }
      else
        { message: msg.inspect }
      end
    end
  end
end

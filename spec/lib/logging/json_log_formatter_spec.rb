require "rails_helper"

RSpec.describe Logging::JsonLogFormatter do
  # Wrap like Rails does at boot, so we test the real tagged-logging integration.
  let(:io) { StringIO.new }
  let(:logger) do
    base = ActiveSupport::Logger.new(io).tap { |l| l.formatter = described_class.new }
    ActiveSupport::TaggedLogging.new(base)
  end
  let(:time) { Time.utc(2026, 12, 14, 9, 30, 15.123r) }

  def lines = io.string.lines.map { |line| JSON.parse(line) }

  it "writes one JSON object per line with UTC ISO 8601 timestamp, level and message" do
    # Call the formatter directly: travel_to would drop the milliseconds we assert on.
    io.write(described_class.new.call("INFO", time, nil, "hello"))

    expect(lines).to contain_exactly(
      "time" => "2026-12-14T09:30:15.123Z", "level" => "INFO", "message" => "hello"
    )
  end

  it "exposes the request id tag as request_id without prefixing the message" do
    logger.tagged("req-123") { logger.warn("slow query") }

    expect(lines.first).to include("request_id" => "req-123", "message" => "slow query")
  end

  it "keeps extra tags in a tags array" do
    logger.tagged("req-123", "UsersController") { logger.info("x") }

    expect(lines.first).to include("request_id" => "req-123", "tags" => [ "UsersController" ])
  end

  it "serialises exceptions with class, message and backtrace" do
    error = RuntimeError.new("boom").tap { |e| e.set_backtrace([ "app/x.rb:1" ]) }
    logger.error(error)

    expect(lines.first).to include(
      "message" => "boom", "error_class" => "RuntimeError", "backtrace" => [ "app/x.rb:1" ]
    )
  end

  it "returns blank tags_text so Rails code that prefixes tags itself doesn't duplicate request_id" do
    # ActionDispatch::DebugExceptions builds "#{tags_text}message" for error logs.
    logger.tagged("req-123") { expect(logger.formatter.tags_text).to eq("") }
  end
end

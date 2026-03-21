module QueueHealth
  QUEUE_ERROR_CLASSES = %w[
    RedisClient::CannotConnectError
    RedisClient::ConnectionError
    RedisClient::UnsupportedServer
    RedisClient::CommandError
    Redis::CannotConnectError
    Errno::ECONNREFUSED
  ].freeze

  module_function

  def available?
    return true unless sidekiq_adapter?

    Sidekiq.redis { |connection| connection.ping == "PONG" }
  rescue StandardError => error
    Rails.logger.warn("[QueueHealth] Redis unavailable: #{error.class}: #{error.message}")
    false
  end

  def unavailable_error?(error)
    current = error

    while current
      return true if QUEUE_ERROR_CLASSES.include?(current.class.name)

      message = current.message.to_s
      return true if message.include?("requires Redis 6+")
      return true if message.include?("unknown command `HELLO`")

      current = current.cause
    end

    false
  end

  def sidekiq_adapter?
    ActiveJob::Base.queue_adapter.class.name == "ActiveJob::QueueAdapters::SidekiqAdapter"
  end
end
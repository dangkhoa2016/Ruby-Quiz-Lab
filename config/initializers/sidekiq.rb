Sidekiq.configure_server do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }

  log_level = Logger.const_get(Rails.application.config.log_level.to_s.upcase)
  rails_log_enabled = RubyQuizLab::Application.rails_log_enabled?(default: true)
  sql_query_log_enabled = RubyQuizLab::Application.sql_query_log_enabled?(default: Rails.env.development?)

  tagged_logger = if rails_log_enabled
    RubyQuizLab::Application.build_logger(
      level: log_level,
      log_path: Rails.root.join("log", "sidekiq_#{Rails.env}.log"),
      rotate: { count: 10, size: 50.megabytes }
    )
  else
    RubyQuizLab::Application.build_null_logger
  end

  config.logger = tagged_logger
  Rails.logger = tagged_logger
  ActiveRecord::Base.logger = if sql_query_log_enabled
    rails_log_enabled ? tagged_logger : RubyQuizLab::Application.build_stdout_logger(level: Rails.application.config.log_level)
  end
  ActiveJob::Base.logger = tagged_logger if defined?(ActiveJob::Base)
end

Sidekiq.configure_client do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }
end

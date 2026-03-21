require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_mailbox/engine"
require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module RubyQuizLab
  class Application < Rails::Application
    def self.env_flag(name, default:)
      value = ENV[name]
      return default if value.nil?

      ActiveModel::Type::Boolean.new.cast(value)
    end

    def self.rails_log_enabled?(default: true)
      env_flag("RAILS_LOG_ENABLED", default: default)
    end

    def self.sql_query_log_enabled?(default: Rails.env.development?)
      env_flag("SQL_QUERY_LOG_ENABLED", default: default)
    end

    def self.verbose_query_logs_enabled?(default: Rails.env.development?)
      env_flag("VERBOSE_QUERY_LOGS", default: default)
    end

    def self.build_stdout_logger(level:)
      logger = ActiveSupport::Logger.new($stdout)
      logger.level = normalize_log_level(level)
      logger.formatter = Logger::Formatter.new
      ActiveSupport::TaggedLogging.new(logger)
    end

    def self.build_logger(level:, log_path: nil, rotate: nil, stdout: true)
      normalized_level = normalize_log_level(level)
      loggers = []

      if stdout
        stdout_logger = ActiveSupport::Logger.new($stdout)
        stdout_logger.level = normalized_level
        stdout_logger.formatter = Logger::Formatter.new
        loggers << stdout_logger
      end

      if log_path
        log_path.dirname.mkpath
        file_logger = if rotate
          ActiveSupport::Logger.new(log_path, rotate.fetch(:count, 10), rotate.fetch(:size, 50.megabytes))
        else
          ActiveSupport::Logger.new(log_path)
        end
        file_logger.level = normalized_level
        file_logger.formatter = Logger::Formatter.new
        loggers << file_logger
      end

      return build_null_logger if loggers.empty?
      return ActiveSupport::TaggedLogging.new(loggers.first) if loggers.one?

      ActiveSupport::TaggedLogging.new(ActiveSupport::BroadcastLogger.new(*loggers))
    end

    def self.build_null_logger
      logger = ActiveSupport::Logger.new(File::NULL)
      logger.level = Logger::UNKNOWN
      logger.formatter = Logger::Formatter.new
      ActiveSupport::TaggedLogging.new(logger)
    end

    def self.normalize_log_level(level)
      return level if level.is_a?(Integer)

      Logger.const_get(level.to_s.upcase)
    end

    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    # Don't generate system test files.
    config.generators.system_tests = nil

    config.active_job.queue_adapter = :sidekiq
    config.i18n.available_locales = [:vi, :en, :ja]
    config.i18n.default_locale = :vi
    config.i18n.fallbacks = true
  end
end

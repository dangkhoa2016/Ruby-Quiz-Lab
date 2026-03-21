# Rails and Sidekiq Logging Configuration Guide

[Read this guide in Vietnamese](./rails-sidekiq-logging.vi.md)

## Overview

The goal of the change is to make it easy to switch logging behavior between development and production without editing Ruby files each time.

The current setup applies to both background workers and regular Rails commands such as `bin/rails`, `rails runner`, and `rake`.

## Files involved

- `config/application.rb`
- `config/environments/development.rb`
- `config/environments/production.rb`
- `config/initializers/sidekiq.rb`

## What changed

The logging setup now supports environment-variable-based toggles for:

- Main Rails and Sidekiq logs
- SQL query logs from Active Record
- Verbose query annotations
- Log level selection

When Rails logging is enabled:

- regular Rails commands write to both STDOUT and `log/<environment>.log`
- Sidekiq writes to both STDOUT and `log/sidekiq_<environment>.log`

For Sidekiq specifically:

- When Rails logging is enabled, Sidekiq logs are written to both STDOUT and `log/sidekiq_<environment>.log`.
- When Rails logging is disabled, Sidekiq uses a null logger and stops writing normal application logs.
- SQL logging for jobs can still be controlled independently from the main logger.

## Environment variables

### `RAILS_LOG_ENABLED`

Controls the main logger used by Rails and Sidekiq.

This affects web requests, `bin/rails`, `rails runner`, `rake`, and Sidekiq server logs.

- `true`: enable Rails and Sidekiq logs
- `false`: disable Rails and Sidekiq logs

### `SQL_QUERY_LOG_ENABLED`

Controls whether Active Record SQL queries are logged.

- `true`: log SQL queries
- `false`: do not log SQL queries

### `RAILS_LOG_LEVEL`

Controls the logging level when the main logger is enabled.

Common values:

- `debug`
- `info`
- `warn`
- `error`

### `VERBOSE_QUERY_LOGS`

Controls verbose query annotations, such as source-code hints attached to SQL logs.

- `true`: include verbose query annotations
- `false`: disable verbose query annotations

## Quick reference

| Variable | Affects | Default in development | Default in production |
| --- | --- | --- | --- |
| `RAILS_LOG_ENABLED` | Rails requests, `bin/rails`, `rails runner`, `rake`, Sidekiq server logs | `true` | `true` |
| `SQL_QUERY_LOG_ENABLED` | Active Record SQL logs in Rails and Sidekiq processes | `true` | `false` |
| `RAILS_LOG_LEVEL` | Main logger verbosity for Rails and Sidekiq | `debug` | `info` |
| `VERBOSE_QUERY_LOGS` | SQL log annotations with source hints | `true` | `false` |

## Logging flow

```mermaid
flowchart TD
  A[Rails requests and commands] --> B{RAILS_LOG_ENABLED}
  S[Sidekiq jobs and server] --> B
  B -- true --> C[Tagged logger]
  C --> D[STDOUT]
  C --> E[log environment file]
  S --> F[log sidekiq_environment file]
  G{SQL_QUERY_LOG_ENABLED} --> H[ActiveRecord SQL logger]
  H --> D
  H --> E
  B -- false --> I[Null logger]
```

## Default behavior by environment

### Development

- `RAILS_LOG_ENABLED=true`
- `SQL_QUERY_LOG_ENABLED=true`
- `VERBOSE_QUERY_LOGS=true`
- `RAILS_LOG_LEVEL=debug`

This gives full visibility while developing and debugging jobs.

With the default configuration, Rails commands write to `log/development.log` and Sidekiq writes to `log/sidekiq_development.log`.

### Production

- `RAILS_LOG_ENABLED=true`
- `SQL_QUERY_LOG_ENABLED=false`
- `VERBOSE_QUERY_LOGS=false`
- `RAILS_LOG_LEVEL=info`

This keeps production logs cleaner and reduces SQL log noise unless explicitly enabled.

With the default configuration, Rails commands write to `log/production.log` and Sidekiq writes to `log/sidekiq_production.log`.

## Rails command behavior details

The main Rails logger is configured in the environment files.

When `RAILS_LOG_ENABLED=true`, commands such as `bin/rails db:drop db:create db:schema:load`, `rails runner`, and `bundle exec rake topics:import` write to both:

- STDOUT
- `log/<environment>.log`

When `RAILS_LOG_ENABLED=false`, the main Rails logger switches to a null logger, so regular Rails command logs are no longer written to the environment log file.

## Sidekiq behavior details

In `config/initializers/sidekiq.rb`, the logger is built like this:

1. Read the current Rails log level.
2. Check whether Rails logging is enabled.
3. Check whether SQL query logging is enabled.
4. If Rails logging is enabled:
   - create a file logger at `log/sidekiq_<environment>.log`
   - create a STDOUT logger
   - broadcast log output to both destinations
5. If Rails logging is disabled:
   - use a null logger
6. If SQL logging is enabled:
   - attach `ActiveRecord::Base.logger`
   - when the main logger is off, SQL logs can still be sent to STDOUT through a dedicated logger

This separation is useful when you want to suppress general application logs but still inspect database activity.

## Common usage examples

### Disable all Sidekiq and Rails logs

```bash
RAILS_LOG_ENABLED=false bundle exec sidekiq
```

### Keep Sidekiq logs but disable SQL query logs

```bash
SQL_QUERY_LOG_ENABLED=false bundle exec sidekiq
```

### Enable SQL query logs in production for a short debugging session

```bash
RAILS_ENV=production SQL_QUERY_LOG_ENABLED=true bundle exec sidekiq
```

### Increase log detail temporarily

```bash
RAILS_LOG_LEVEL=debug bundle exec sidekiq
```

### Run Rails commands and keep logs in the environment file

```bash
bin/rails db:drop db:create db:schema:load
rails runner db/seeds/01_users.rb
bundle exec rake topics:import
```

## Recommended usage

- Use the defaults in development.
- Keep SQL logging disabled in production unless you are debugging a real issue.
- Prefer short-lived overrides instead of permanently increasing production verbosity.
- If you need to debug job SQL behavior, enable `SQL_QUERY_LOG_ENABLED=true` without changing application code.
- If you expect Rails command output to remain in `log/<environment>.log`, keep `RAILS_LOG_ENABLED=true`.

## Related source files

- [Application settings](../config/application.rb)
- [Development environment](../config/environments/development.rb)
- [Production environment](../config/environments/production.rb)
- [Sidekiq initializer](../config/initializers/sidekiq.rb)

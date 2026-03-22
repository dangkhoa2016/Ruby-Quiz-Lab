# RubyQuizLab Environment Variables Guide

[Read this guide in Vietnamese](./environment-variables.vi.md)

## Overview

This document summarizes the environment variables currently used by the RubyQuizLab codebase and explains how to prepare values for development, staging, and production.

The current application defines these Rails environments only:

- `development`
- `test`
- `production`

There is no dedicated `staging` Rails environment file yet. For staging deployments, use `RAILS_ENV=production` and keep staging-specific values in a separate env file.

## Source files inspected

The environment variable list in this guide is based on the current code in:

- `config/application.rb`
- `config/environments/development.rb`
- `config/environments/production.rb`
- `config/environments/test.rb`
- `app/helpers/application_helper.rb`
- `config/puma.rb`
- `config/cable.yml`
- `config/queue.yml`
- `config/initializers/sidekiq.rb`
- `config/initializers/cache_store.rb`
- `config/deploy.yml`
- `.kamal/secrets`
- `lib/tasks/import_topics.rake`

## Environment files in the repository

The repository includes these sample files:

- `.env.example`: full reference list
- `.env.development.example`: recommended local development values
- `.env.staging.example`: recommended staging values
- `.env.production.example`: recommended production values

## Environment variables found in code

### Runtime variables

#### `RAILS_ENV`

Controls the Rails environment.

- Development: `development`
- Staging: `production`
- Production: `production`

#### `RAILS_MASTER_KEY`

Required for production-like boot and Kamal deployments.

This is the most important required secret in the current deployment flow.

#### `PORT`

Used by Puma to choose the listen port.

Default in the sample files: `3000`

#### `RAILS_MAX_THREADS`

Used by Puma and the SQLite connection pool configuration.

Default in the sample files: `5`

#### `RAILS_LOG_LEVEL`

Controls Rails log verbosity.

Recommended values:

- Development: `debug`
- Staging: `info`
- Production: `info`

#### `RAILS_LOG_ENABLED`

Controls whether the main Rails logger is enabled.

Recommended values:

- Development: `true`
- Staging: `true`
- Production: `true`

#### `SQL_QUERY_LOG_ENABLED`

Controls Active Record SQL logging.

Recommended values:

- Development: `true`
- Staging: `false`
- Production: `false`

#### `VERBOSE_QUERY_LOGS`

Controls verbose SQL query annotations.

Recommended values:

- Development: `true`
- Staging: `false`
- Production: `false`

#### `RAILS_TURBO_PREFETCH`

Controls Rails Turbo link prefetching.

The application currently treats this variable as `true` when it is not set.

Set `RAILS_TURBO_PREFETCH=false` to disable prefetching across the app.

Recommended values:

- Development: `true`
- Staging: `true`
- Production: `true`

#### `REDIS_URL`

Used by:

- Sidekiq
- Redis cache store initializer
- Action Cable fallback in development

Typical local value:

```bash
REDIS_URL=redis://127.0.0.1:6379/0
```

#### `ACTION_CABLE_REDIS_URL`

Optional override for Action Cable Redis in development.

If not set, the code falls back to `REDIS_URL`.

#### `JOB_CONCURRENCY`

Used in `config/queue.yml` to set worker process count.

Default sample value: `1`

#### `SOLID_QUEUE_IN_PUMA`

Controls whether the Solid Queue supervisor runs inside Puma.

Recommended values:

- Development: `false`
- Staging: `true` for a single-server deploy
- Production: `true` for a single-server deploy

Set this to `false` if jobs run on a separate process or machine.

### CI and task variables

#### `CI`

Used by the test environment to decide whether eager loading should be enabled.

#### `FILE`

Used by the topic import rake task.

Example:

```bash
FILE=tmp/docs/topics_rails_notes.json
```

#### `DRY_RUN`

Used by the topic import rake task to simulate an import without saving changes.

Example:

```bash
DRY_RUN=true
```

### Deploy tooling and optional hook variables

#### `KAMAL_REGISTRY_PASSWORD`

Needed only if the container registry requires authentication.

#### `GITHUB_TOKEN`

Optional. Needed only if the image build or Kamal hooks require GitHub access.

#### `KAMAL_DESTINATION`

Optional. Useful only when working with custom Kamal hooks or destination-specific deployment flows.

## Minimum environment variables by environment

### Development

Practical minimum:

```bash
RAILS_ENV=development
REDIS_URL=redis://127.0.0.1:6379/0
ACTION_CABLE_REDIS_URL=redis://127.0.0.1:6379/0
```

Notes:

- SQLite is already configured locally, so no database ENV is required.
- `RAILS_MASTER_KEY` is usually not required for normal development.

### Staging

Current minimum for deploy and boot:

```bash
RAILS_ENV=production
RAILS_MASTER_KEY=replace-with-staging-master-key
```

Conditionally required:

- `KAMAL_REGISTRY_PASSWORD`
- `GITHUB_TOKEN`

Operationally recommended:

```bash
RAILS_LOG_LEVEL=info
RAILS_LOG_ENABLED=true
SQL_QUERY_LOG_ENABLED=false
VERBOSE_QUERY_LOGS=false
RAILS_TURBO_PREFETCH=true
SOLID_QUEUE_IN_PUMA=true
```

### Production

Current minimum for deploy and boot:

```bash
RAILS_ENV=production
RAILS_MASTER_KEY=replace-with-production-master-key
```

Conditionally required:

- `KAMAL_REGISTRY_PASSWORD`
- `GITHUB_TOKEN`

Operationally recommended:

```bash
RAILS_LOG_LEVEL=info
RAILS_LOG_ENABLED=true
SQL_QUERY_LOG_ENABLED=false
VERBOSE_QUERY_LOGS=false
RAILS_TURBO_PREFETCH=true
SOLID_QUEUE_IN_PUMA=true
```

## Why Redis is optional in production right now

The current production path uses:

- `solid_queue`
- `solid_cable`
- `solid_cache`
- SQLite files stored under `/rails/storage`

Because of that, Redis is not a hard production dependency for the current runtime path.

Redis is still relevant when:

- you continue to run Sidekiq in staging or production
- you intentionally switch Action Cable to Redis
- you want Redis-backed caching behavior instead of the current production defaults

## Kamal deployment notes

The current repository assumes:

- `RAILS_MASTER_KEY` is injected as a Kamal secret
- `SOLID_QUEUE_IN_PUMA` is enabled in `config/deploy.yml`
- application data lives in the mounted volume `ruby_quiz_lab_storage:/rails/storage`
- the default Docker build target is `amd64`

Typical deployment flow:

1. Copy the appropriate sample env file.
2. Replace sample values with real secrets and infrastructure values.
3. Make `RAILS_MASTER_KEY` available through `.kamal/secrets` or your secret manager.
4. Update `config/deploy.yml` for real servers, registry, and proxy settings.
5. Run `bin/kamal setup`.
6. Run `bin/kamal deploy`.

## Important current limitations

- There is no dedicated `config/environments/staging.rb` yet.
- The deploy configuration still contains placeholder hosts and registry settings.
- Production SSL and proxy settings are present as comments and still need real infrastructure values.

## Recommended next steps

1. Add a dedicated `staging.rb` environment if staging behavior needs to differ from production.
2. Replace placeholder values in `config/deploy.yml` before the first real deployment.
3. Decide whether staging and production should keep using Sidekiq or fully standardize on Solid Queue.
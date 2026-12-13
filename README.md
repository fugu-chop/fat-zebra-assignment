# Users API

Rails 8.1 API (Ruby 3.4) for listing, creating and updating users, with session login and a plain-JS SPA.

## Run

```sh
docker compose up --build        # app on http://localhost:3000, health check at /up
```

The entrypoint runs `db:prepare` and `db:seed` when the server boots.

## Test & lint

```sh
docker compose run --rm -e RAILS_ENV=test app bundle exec rspec
docker compose run --rm app bin/rubocop
```

## Layout

| Path | Purpose |
|---|---|
| `app/domain/` | Domain layer (bounded contexts: `People`, `Access`), plain Ruby |
| `lib/logging/json_log_formatter.rb` | JSON log lines with `time`, `level`, `request_id` |
| `Dockerfile.dev` + `docker-compose.yml` | Dev/test environment (Postgres 17) |
| `Dockerfile` | Production image (Rails default) |

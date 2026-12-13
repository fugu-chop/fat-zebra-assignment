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

Domain unit specs (`spec/domain`, `spec/fakes`) use `spec/domain_helper.rb`, which skips Rails and the database. With Ruby 3.4 installed locally, they run without Docker:

```sh
bundle exec rspec spec/domain spec/fakes
```

## End-to-end tests (Playwright)

Browser tests for the SPA live in `e2e/`. Playwright starts its own server (the `e2e` compose service, port 3001) against a separate `users_api_e2e` database that is reset and seeded on every run, so your dev data is untouched. They use your installed Google Chrome; set `PLAYWRIGHT_CHANNEL=chromium` (and run `npx playwright install chromium`) to use Playwright's bundled browser instead.

```sh
cd e2e
npm install
npm test             # headless run
npm run report       # open the HTML report (traces/screenshots on failure)
```

## Layout

| Path | Purpose |
|---|---|
| `app/domain/` | Domain layer (bounded contexts: `People`, `Access`), plain Ruby |
| `app/repositories/` | ActiveRecord-backed repositories (infrastructure adapters for the domain) |
| `lib/logging/json_log_formatter.rb` | JSON log lines with `time`, `level`, `request_id` |
| `Dockerfile.dev` + `docker-compose.yml` | Dev/test environment (Postgres 17) |
| `Dockerfile` | Production image (Rails default) |

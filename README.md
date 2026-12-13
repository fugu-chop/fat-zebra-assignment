# Users API

A versioned Rails 8.1 JSON API (Ruby 3.4, PostgreSQL 17) for listing, creating and updating users, with session login, role-based access and a small plain-JavaScript SPA. Runs in Docker.

## Quick start

```sh
docker compose up --build
```

Open http://localhost:3000 and log in:

| Account | Password | Can |
|---|---|---|
| `admin@example.com` | `admin-pass-123` | list, create, update users |
| `viewer@example.com` | `viewer-pass-123` | list users |

On boot the container runs `db:prepare` and `db:seed`. Seeding is idempotent: it creates only what is missing and never resets a password. There is no sign-up; accounts come from the seeds.

Health check: `GET /up`.

## API

All endpoints live under `/api/v1` and speak JSON.

| Method | Path | Who | Success | Errors |
|---|---|---|---|---|
| `POST` | `/session` | anyone | `201` account + session cookie | `401` bad credentials, `429` rate limited |
| `GET` | `/session` | logged in | `200` current account | `401` |
| `DELETE` | `/session` | logged in | `204` | `401` |
| `GET` | `/users?page=&per_page=` | admin, viewer | `200` page of users + `meta` | `401` |
| `POST` | `/users` | admin | `201` created user | `400`, `401`, `403`, `422` |
| `PATCH` | `/users/:id` | admin | `200` updated user | `400`, `401`, `403`, `404`, `422` |

**User JSON:** `id`, `first_name`, `last_name`, `date_of_birth` (`YYYY-MM-DD`), `created_at`, `updated_at` (ISO 8601, UTC).

**Validation:** names required, at most 100 characters (surrounding whitespace trimmed). `date_of_birth` required, strict `YYYY-MM-DD`, and in the past. `PATCH` validates only the fields sent.

**Paging:** `page` defaults to 1. `per_page` defaults to 25 and is capped at 100. Invalid values fall back to the defaults. Sorted case-insensitively by last name, then first name.

**Errors** always use one shape; branch on `code`, not `message`:

```json
{ "error": { "code": "validation_failed", "message": "Validation failed",
             "details": { "date_of_birth": ["must be in the past"] } } }
```

Codes: `unauthenticated`, `invalid_credentials`, `forbidden`, `not_found`, `validation_failed`, `bad_request`, `unsupported_media_type`, `cross_origin_request`, `rate_limited`, `internal_error`.

### Example session with curl

```sh
# Log in; -c stores the session cookie
curl -c jar -H 'Content-Type: application/json' \
  -d '{"email_address":"admin@example.com","password":"admin-pass-123"}' \
  localhost:3000/api/v1/session

# List (second page of 10)
curl -b jar 'localhost:3000/api/v1/users?page=2&per_page=10'

# Create
curl -b jar -H 'Content-Type: application/json' \
  -d '{"user":{"first_name":"Ada","last_name":"Lovelace","date_of_birth":"1815-12-10"}}' \
  localhost:3000/api/v1/users

# Partial update (USER_ID = an id from the list or create response)
curl -b jar -X PATCH -H 'Content-Type: application/json' \
  -d '{"user":{"last_name":"King"}}' localhost:3000/api/v1/users/$USER_ID

# Log out (the cookie stops working immediately)
curl -b jar -X DELETE localhost:3000/api/v1/session
```

## Security model

- **Sessions:** login creates a `sessions` row. A signed, `httpOnly`, `SameSite=Strict` cookie holds its id. Sessions expire after 12 hours. Logout deletes the row, so a copied cookie stops working at once.
- **Authorisation:** `Access::UserPolicy` is the single source of truth (admin: list/create/update; viewer: list) and fails closed. Permissions are checked before any lookup, so a viewer can't probe which ids exist.
- **CSRF** (cookie-authenticated API without Rails' authenticity tokens):
  - the `SameSite=Strict` cookie
  - JSON-only request bodies (`415` otherwise)
  - a foreign `Origin` header is rejected with `403`
- **Login:** rate limited to 10 attempts per 3 minutes per IP. The same `401` is returned for an unknown email or a wrong password. Email and password are filtered from logs.
- **SPA:** user data is only written with `textContent`, and a Content Security Policy forbids inline script and style.
- **Errors:** unexpected exceptions return a generic `500`. They are logged with `Controller#action`, error class, message and backtrace.

## Architecture

```
HTTP ─▶ Api::V1::UsersController   thin: authorise → call service → render
          ├─▶ Access::UserPolicy             who may do what      (app/domain/access)
          ├─▶ People::List / Create / Update  use cases → Result   (app/domain/people)
          │      ├─▶ People::Contract          validation, no DB
          │      └─▶ repository (injected)     ◀── People::Repository (app/repositories, ActiveRecord)
          │                                    ◀── FakeUserRepository (specs, in memory)
          └─▶ Api::V1::UserSerializer         versioned JSON shape

Identity & Access:  Account ──< Session      (Authentication concern sets Current.account)
```

- **Two bounded contexts.** `Account` (who can log in) is separate from `User` (the people being managed): a `User` has no credentials, so creating one never creates a login.
- **Models are persistence only.** `::User` has no validations or behaviour. Rules live in `People::Contract`, backed by database constraints.
- **Services return `Shared::Result`** (`value`, `code`, `errors`) for expected failures. Exceptions are reserved for real faults. The controller maps `code` to an HTTP status.
- **The repository is injected.** Services get the ActiveRecord repository in production and an in-memory fake in unit specs. One shared spec (`spec/support/shared_examples/user_repository.rb`) runs against both, so the fake can't drift.
- **The domain doesn't depend on Rails.** `app/domain` loads without Rails or a database (see `spec/domain_helper.rb`).

| Path | Purpose |
|---|---|
| `app/domain/` | `People` and `Access` contexts, plain Ruby |
| `app/repositories/` | ActiveRecord-backed repository (infrastructure adapter) |
| `app/controllers/api/v1/` | Versioned HTTP layer |
| `app/controllers/concerns/` | `Authentication`, `CsrfGuard`, `ErrorRendering` |
| `app/serializers/api/v1/` | Versioned JSON shapes (explicit allow-lists) |
| `lib/database_seeder.rb` | Idempotent seeds |
| `lib/logging/json_log_formatter.rb` | One JSON log line per entry: `time`, `level`, `request_id`, `message` |
| `public/` | SPA (`index.html`, `app.js`, `app.css`), no build step |
| `e2e/` | Playwright browser tests |

## Testing

```sh
# Full RSpec suite: unit, repository and request specs
docker compose run --rm -e RAILS_ENV=test app bundle exec rspec

# Domain unit specs only: no Rails, no database, no Docker (needs Ruby 3.4.13 locally)
bundle exec rspec spec/domain spec/fakes

# Browser tests: Playwright starts its own server on :3001 against a separate
# users_api_e2e database, reset and seeded every run (dev data untouched)
cd e2e && npm install && npm test
npm run report   # HTML report, with traces and screenshots of failures
```

The e2e tests use your installed Google Chrome. To use Playwright's bundled browser instead, set `PLAYWRIGHT_CHANNEL=chromium` and run `npx playwright install chromium`.

| Layer | Spec location | Needs |
|---|---|---|
| Domain (contract, services, policy) | `spec/domain/` | nothing |
| Repository (ActiveRecord) | `spec/repositories/` | Postgres |
| Models, seeds, config | `spec/models/`, `spec/lib/`, `spec/users_api/` | Postgres |
| HTTP (every status in the API table) | `spec/requests/` | Postgres |
| Browser | `e2e/tests/` | Docker + Chrome |

## Lint and security

```sh
docker compose run --rm app bin/rubocop
docker compose run --rm app bin/brakeman --no-pager
docker compose run --rm app bin/bundler-audit
```

GitHub Actions (`.github/workflows/ci.yml`) runs Brakeman, bundler-audit, RuboCop and RSpec. The Playwright suite is not in CI yet.

## Configuration

| Variable | Used for | Default |
|---|---|---|
| `DB_HOST`, `DB_USERNAME`, `DB_PASSWORD` | Postgres connection | set by `docker-compose.yml` |
| `DB_NAME` | development database name (the e2e service uses `users_api_e2e`) | `users_api_development` |
| `SEED_ADMIN_PASSWORD`, `SEED_VIEWER_PASSWORD` | seeded account passwords; **required in production** | dev defaults above |
| `RAILS_LOG_LEVEL` | production log level | `info` |

## Production notes

`Dockerfile` is Rails' production image. It is not exercised by this repo's tests. To run it:

- **TLS:** put a TLS-terminating proxy in front. `config.force_ssl` is on, and the session cookie is `secure` in production.
- **Secrets and config:** provide `RAILS_MASTER_KEY`, the `DB_*` variables and both `SEED_*` passwords. Production seeding refuses to run without the passwords and creates no sample users.
- **Rate limiting:** counters live in `Rails.cache`. With several app processes, use a shared cache store (e.g. Redis or Solid Cache), or each process counts separately.

## Known limitations and next steps

- Expired session rows are ignored but never deleted; a periodic cleanup job would remove them.
- No `GET /users/:id` or `DELETE`, since the requirements list only list, create and update.
- Two concurrent edits to the same field: the last write wins. Optimistic locking (`lock_version`, `409 Conflict`) would prevent that.
- The Playwright suite runs locally only; a CI job would need Docker Compose and Chrome on the runner.

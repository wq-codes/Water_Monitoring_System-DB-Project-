# Water Monitoring Backend

Python 3.11+ and FastAPI, using MySQL Connector/Python directly. React can consume the API under `/api/v1`. The existing database defines the available operations; the backend adds no tables, columns, procedures, migrations, or ORM.

## Install and configure

Run these commands from the project root:

```sh
cd backend
uv sync --locked
cp .env.example .env
```

Edit `backend/.env`. Set `DB_USER` and `DB_PASSWORD` for your existing MySQL installation. Replace `JWT_SECRET` with a random secret, generated for example with `openssl rand -hex 32`. Placeholder secrets are rejected. `DB_NAME` is fixed to `water_monitoring`. `DB_UNIX_SOCKET` is optional for a local MySQL socket. Environment variables override the file, which is loaded from `backend/.env` regardless of the working directory.

If the existing database is already installed, use it directly. For a fresh installation only, run the original loader from the project root:

```sh
mysql -u root -p < database/99_run_all.sql
```

The application never runs this loader automatically. Use MySQL 8.0.16+ with enforced check constraints. The database account needs permission to execute the existing procedures and read the existing tables and views; the database administrator should configure the procedure definer and account grants for the installation. Use a separate application account in `.env`.

## Create the first Administrator

From `backend/`, run:

```sh
uv run python -m app.cli create-admin --username admin --email admin@example.com
```

Enter and confirm a password of 10–128 characters at the hidden prompts. The command hashes it with Argon2 and calls `sp_create_first_admin`. A database advisory lock serializes simultaneous setup commands. The procedure refuses to create another Administrator once one exists. This operation has no public HTTP endpoint.

## Run

From `backend/`:

```sh
uv run uvicorn app.main:create_app --factory --reload --host 127.0.0.1 --port 8000
```

Open [Swagger UI](http://127.0.0.1:8000/docs) for the complete endpoint catalog and request models. Use **Authorize** with an account username and password. Swagger uses the form-based `/api/v1/auth/token` endpoint. The React application can use the JSON-based `/api/v1/auth/login` endpoint.

`GET /health/live` checks the running API. `GET /health/ready` checks database connectivity and access to the Role table. Pool connections are opened on first database use; the liveness endpoint remains available during a database outage. Set `APP_ENV=production` and omit `--reload` when deploying; production disables the documentation and OpenAPI endpoints. CORS defaults to React/Vite on `localhost:5173` and `127.0.0.1:5173`. Configure `CORS_ORIGINS` as a JSON array of exact frontend origins.

## Authentication and permissions

Public registration always calls `sp_register_consumer` and assigns the Consumer role. Clients cannot submit roles, password hashes, collector identities, or supply recorder identities. Employee creation is restricted to the Administrator and accepts only Operator or Technician. Login accepts a username or email. Passwords are never returned or included in validation error details.

Login returns `access_token`, `token_type`, `expires_in`, and the signed-in `user`. Send subsequent requests with `Authorization: Bearer <access_token>`. Tokens expire after 30 minutes by default and validate their signature, issuer, audience, and subject. The backend rechecks the account status and current role on every authenticated request. Tokens are stateless; clients sign out by clearing their token, and disabling an account in the database prevents its existing tokens from being used. Refresh tokens and password reset are outside the existing database workflow.

- Administrator: employee management, infrastructure setup, assignments, monitoring, maintenance, meters, tariff, billing, and all reports.
- Operator: read operational records; submit readings, samples, results, alerts, and work orders for stations in their assigned zones; update those alerts; submit zone supply as the assigned active Operator. Administrators do not impersonate an Operator to record supply.
- Technician: read operational records and reports, see only their own work orders, and update the status of their assigned work orders.
- Consumer: read only their own profile, meters, meter readings, bills, and usage/bill reports, plus the current tariff.

## Endpoints

All paths below have the `/api/v1` prefix. Swagger documents the exact fields and constraints.

- Accounts: `POST /auth/register`, `POST /auth/login`, `POST /auth/token`, `GET /auth/me`, `POST /employees`; administrator-only `GET /users` and `GET /roles`.
- Overview: `GET /dashboard` returns network totals for staff or only the signed-in consumer's meter, reading, and bill summary.
- Infrastructure: `GET` and administrator `POST` for `/water-sources`, `/treatment-plants`, `/source-plant-links`, `/reservoirs`, `/zones`, `/reservoir-zone-links`, `/pipes`, `/stations`, `/measurement-types`, and `/sensors`.
- Monitoring: `GET` and authorized `POST` for `/sensor-readings`, `/water-samples`, `/sample-results`, and `/alerts`; `PATCH /alerts/{alert_id}/status`.
- Supply: `PUT /zones/{zone_id}/operator`, `GET /zone-supplies`, and assigned-Operator `POST /zone-supplies`.
- Maintenance: `GET` and authorized `POST /work-orders`, `PUT /work-orders/{work_order_id}/technician`, and `PATCH /work-orders/{work_order_id}/status`.
- Consumers and billing: `GET /consumers`, `GET` and administrator `POST` for `/water-meters`, `/meter-readings`, and `/bills`; `GET /tariff` and administrator `PUT /tariff`.
- Reports: `GET /reports/sensor-readings`, `/reports/sample-results`, `/reports/alerts`, `/reports/zone-supply`, `/reports/consumer-usage`, `/reports/consumer-bills`, and `/reports/open-work-orders`.

Record collections with a single primary key also support `GET /{collection}/{id}`. Link collections have composite keys and expose lists and creation only. Update/delete operations without an existing procedure are deliberately absent.

## API conventions for React

Write and detail responses contain `{"data": {...}}`. Collection and report responses contain `{"data": [...], "limit": 100, "offset": 0, "has_more": false}`. The maximum page size is 500. Record lists paginate in MySQL. Existing report procedures return complete filtered result sets, so the API slices those results after the procedure runs; use station/consumer/date filters for larger reports. This preserves the existing procedure signatures.

Catalog lists accept `limit`, `offset`, and optional `filter_by`/`filter_value` pairs for supported foreign keys. For example, `/sensors?filter_by=station_id&filter_value=1`. The allowed filter fields appear in Swagger. Identifiers and SQL object names are allowlisted, and all user-supplied values are bound parameters.

Report filters include `from_time` and `to_time`, plus the station, measurement, status, severity, zone, or consumer filters supported by each original procedure. Consumer reports automatically use the signed-in consumer and reject another consumer's identifier.

Send decimal quantities as strings, such as `"125.000"`. Responses preserve database decimals as strings, including bill amounts, to avoid floating-point rounding. The backend validates field lengths, identifier bounds, decimal precision, enum values, period order, and exactly one alert source.

Use ISO 8601 timestamps at whole-second precision, for example `2026-12-15T10:30:00Z`. Offset-aware inputs are converted to UTC. Naive timestamps are interpreted as UTC, and MySQL sessions use UTC. MySQL DATETIME values return without a timezone suffix; React should treat these as UTC when displaying local time. Fractional seconds are rejected because the existing columns do not store them. If an existing installation stores local-time DATETIME values, reconcile that convention before sending UTC data; the backend does not rewrite existing timestamps.

Errors contain `{"error": {"code": "...", "message": "..."}, "request_id": "..."}`. Validation errors also contain field locations and messages. Status codes include 401 for invalid credentials, 403 for permissions, 404 for missing/inaccessible records, 409 for duplicates/overlapping bills, 422 for validation and procedure business rules, and 503 for database availability/configuration errors. Responses include `X-Request-ID`. SQL details and credentials are not exposed.

## Database behavior

All application writes use the 26 existing write procedures. Six report procedures and the private Administrator setup procedure complete the 33-procedure integration. The API uses parameterized `SELECT` queries for login, record lists, ownership checks, and the existing open-work-orders view, because the database has no procedures for those reads. FastAPI handles HTTP; MySQL Connector/Python handles the connection pool and procedure calls.

Each database request uses one transaction. The API drains procedure result sets before reusing a connection, translates procedure rejection messages into HTTP errors, commits before returning a successful response, and rolls back failed multi-step operations. Meter reading and bill writes lock the existing meter row to serialize concurrent requests. Work order assignments/status updates and zone assignments/supply submissions similarly lock their parent rows. These locks apply to this backend's requests; other tools writing directly to the database must follow the same locking rules to provide the same concurrency guarantees.

The backend preserves the original flat-rate billing formula and overlap checks. It adds no automatic alert thresholds, payment tracking, new account roles, or database objects.

## Tests

From `backend/`:

```sh
uv run pytest -q
uv run ruff check .
uv run ruff format --check .
```

The default suite runs without a database and skips integration tests. Integration tests require a separate, disposable MySQL instance loaded with `database/99_run_all.sql`, running at a socket beneath `/tmp/water-monitoring-*`. They refuse other socket paths and non-test Administrator accounts. They create test records and should never run against your working database.

```sh
WATER_TEST_MYSQL_SOCKET=/tmp/water-monitoring-mysql/mysql.sock uv run pytest -q
```

Integration coverage includes the 33 existing procedures, the full infrastructure-to-billing flow, authorization and ownership, procedure errors, duplicate/overlapping billing, concurrent bill requests, and rollback behavior. Unit checks verify SQL delimiters/comments, table/procedure contracts, password handling, token validation, decimal/time validation, result-set draining, safe error responses, CORS, and API documentation.

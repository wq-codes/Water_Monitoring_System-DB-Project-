# Smart Water Resource and Monitoring System

This project contains the original MySQL database, a Python FastAPI backend, and a React frontend for the smart water resource and monitoring system.

## Backend

The backend is in `backend/`. See [backend setup and API documentation](backend/README.md) to configure the database connection, create the first Administrator, run the API, and run tests.

FastAPI serves the HTTP API and `mysql-connector-python` connects directly to MySQL. There is no ORM. All writes and the six existing reports call the database's 33 stored procedures; authentication and record lists use parameterized read-only queries. The backend does not create or migrate database objects. The existing 23 tables, five views, one function, and procedure behavior are preserved.

All SQL comments have been removed. Stored procedures and the function use `DELIMITER //`.

## Frontend

The React frontend is in `frontend/`. It provides the animated landing page, sign-in and consumer registration, a role-aware workspace, database record forms, reports, tariff management, and a clearly labeled read-only example workspace. The landing page uses a Three.js water network that assembles as the user scrolls, GSAP ScrollTrigger, and Lenis. It honors reduced-motion preferences and includes a two-dimensional fallback if WebGL is unavailable.

Use Node.js 22.12 or newer. In two terminals, start the API and frontend:

```sh
cd backend
cp .env.example .env
# Set DB_USER, DB_PASSWORD, JWT_SECRET, and the database connection values in .env.
uv run uvicorn app.main:create_app --factory --reload
```

```sh
cd frontend
npm ci
npm run dev
```

Open `http://127.0.0.1:5173`. Vite forwards `/api` and `/health` to the local FastAPI server. Set `VITE_API_URL` in `frontend/.env` when the API is hosted elsewhere. The frontend uses the existing database through the API and does not seed demo records into MySQL.

The interface exposes every existing write and report flow. It provides create operations plus the existing alert/work-order status and assignment updates. The database has no delete procedures, so the application does not add delete actions or invent extra database objects.

Frontend checks:

```sh
cd frontend
npm test
npm run build
```

## Requirements

- MySQL 8.0.16 or newer (for enforced `CHECK` constraints)
- MySQL command-line client, or MySQL Workbench for running the SQL files one by one

## Database layout

MySQL uses a database as its schema, so these objects are grouped in one database named `water_monitoring`.

```text
database/
  01_create_database.sql
  tables/                 one file for each table
  functions/              one file for each function
  views/                  one file for each view
  procedures/             one file for each procedure
  seed/roles.sql
  99_run_all.sql
```

The tables include the 21 tables in the normalization plan plus `WaterTariff` and `WaterBill` for bill calculation. The scripts include named primary keys, foreign keys, unique constraints, and check constraints. The constraint names describe the table and rule. There are no standalone index scripts; indexes can be added later if needed. Primary, unique, and foreign key constraints may create supporting indexes in MySQL as part of enforcing those constraints.

## Entity map

| Starting entity | Final tables | Purpose |
|---|---|---|
| UserAccount | `Role`, `SystemUser` | Keep fixed roles separate from login accounts. |
| SourcePlantRecord | `WaterSource`, `TreatmentPlant`, `PlantSource`, `Reservoir` | Track sources, plants, source-to-plant links, and plant reservoirs. |
| ZoneSupplyRecord | `DistributionZone`, `ReservoirZone`, `ZoneSupply` | Track zones, reservoir service links, and supplied volume over time. |
| PipelineRecord | `PipeSegment` | Store each pipe and its zone. Zone details stay in `DistributionZone`. |
| SensorLog | `MonitoringStation`, `MeasurementType`, `Sensor`, `SensorReading` | Store stations, measurement types, installed sensors, and timestamped values. |
| QualitySampleSheet | `WaterSample`, `SampleResult` | Store each collected sample and its separate test results. |
| AlertReport | `Alert` | Record an alert connected to one sensor reading or sample result. |
| WorkOrderSheet | `MaintenanceWorkOrder` | Track maintenance tasks, their alert, assignee, and status. |
| ConsumerBill | `Consumer`, `WaterMeter`, `MeterReading`, `WaterTariff`, `WaterBill` | Store consumer profiles, assigned meters, readings, the current rate, and generated bills. |

The main data paths are: source → treatment plant → reservoir → zone supply; operator → distribution zone → zone supply; station → sensor → sensor reading → alert → work order → technician; station → water sample → sample result → alert; and consumer → water meter → meter reading → water bill.

## Create the database

From a terminal with the MySQL client available, run:

```sh
mysql -u root -p < database/99_run_all.sql
```

The script uses MySQL client's `SOURCE` command to load each file in order. From MySQL Workbench, run `01_create_database.sql`, then each file in the `tables`, `functions`, `views`, `procedures`, and `seed` folders.

These scripts build a fresh database. `CREATE TABLE IF NOT EXISTS` does not add new columns to an older database. If an earlier version is already installed, use a fresh database if it contains no data; otherwise plan a migration that preserves the existing data.

## Roles and accounts

The role seed script inserts the fixed roles: Administrator, Operator, Technician, and Consumer. Public registration should only assign the Consumer role. Employee accounts and role assignments should be handled through an authorized administrator flow in the application.

`SystemUser.password_hash` is intended to store a password hash generated by the application, never a plain-text password. A consumer can exist without a portal account; `Consumer.user_id` is nullable for that case.

The first Administrator account is created through a private, one-time backend setup command, not a separate public registration page. After loading the database and seeding roles, the backend can call `sp_create_first_admin` with a username, email, and password hash. The procedure inserts an Administrator account only when one does not already exist.

An authorized Administrator can create Operator and Technician accounts with `sp_create_employee`. The administrator chooses the role after checking the employee's job and qualifications. The procedure accepts only Operator or Technician; the backend must ensure the caller is an Administrator and provide the password hash. The database stores the selected role but does not verify certificates or training.

An authorized Administrator can assign one Operator to each zone with `sp_assign_operator_to_zone`. `sp_add_zone_supply` records supply only for that zone's active Operator, and its table constraints require the reservoir to be linked to the zone. The backend still checks that the person making assignments or supply entries is authorized.

Create a maintenance work order with `sp_create_work_order`, assign it with `sp_assign_technician_to_work_order`, and update it with `sp_update_work_order_status`. The assignment procedure checks that the selected account is an active Technician. `sp_update_alert_status` records alert progress and resolution.

## Frontend and procedures

The procedures support backend requests from the application, including system setup, consumer and employee accounts, zone/operator assignments, supply records, sensor and sample data, alerts, work orders, meter records, and bill generation. Report procedures accept filters and return result sets for the frontend. Views provide reusable query shapes.

| Report | Procedure or view | What it shows |
|---|---|---|
| Sensor readings | `sp_report_sensor_readings` | Readings for a station and time range, with an average for the same measurement type. |
| Sample results | `sp_report_sample_results` | Water test results by station, test type, and time range. |
| Alerts | `sp_report_alerts` | Alerts filtered by status, severity, station, and time range. |
| Zone supply | `sp_report_zone_supply` | Supply record count and total supplied volume by zone and period. |
| Consumer usage | `sp_report_consumer_usage` | Meter readings, previous readings, and usage between readings. |
| Consumer bills | `sp_report_consumer_bills` | Generated bills, including readings, rate, currency, and amount due. |
| Open work orders | `vw_open_work_orders` | Work orders that are Open or In Progress, with station and assignee. |

The procedures demonstrate joins, subqueries, and common functions such as `AVG`, `SUM`, `MAX`, `NOW`, and `TRIM`.

## Bill calculation

The project uses a simple flat rate per meter unit. An Administrator sets the current rate and three-letter currency code with `sp_set_water_tariff`; no real-world rate is assumed or seeded. To generate a bill, call `sp_generate_consumer_bill` with a meter and period. The procedure uses the latest meter reading at or before the period start as the opening reading and the latest reading at or before the period end as the closing reading.

```text
usage = closing reading - opening reading
amount due = round(usage × rate per unit, 2)
```

The bill saves the readings and rate used, so the generated amount stays explainable if the current rate changes later. The period needs a reading at or before both boundaries, and billing periods for the same meter cannot overlap. This basic calculation has no taxes, fixed charges, payment tracking, or tiered rates.

## Frontend screen checklist

- Sign-in and consumer registration.
- Admin dashboard and employee account form (choose Operator or Technician after checking the employee's job and qualifications).
- Water system setup forms for sources, treatment plants, source/plant links, reservoirs, zones, reservoir/zone links, pipes, monitoring stations, measurement types, and sensors.
- Zone operator assignment and an Operator's zone supply entry form.
- Water sample entry and sample test result entry.
- Alert list/detail with status update; alert creation can be initiated from a selected sensor reading or sample result.
- Maintenance work order list/detail, create form, Technician assignment, and status update.
- Consumer meter assignment and meter reading entry.
- Admin tariff setup, bill generation, and bill history screens.
- Report screens/buttons for sensor readings, sample results, alerts, zone supply, consumer usage, and consumer bills; open work orders can use the view.

Alert thresholds are not defined, so alerts are recorded and reported but are not generated automatically from readings.

## Notes

- A `WaterSample` can have multiple `SampleResult` rows.
- A `Sensor` belongs to one monitoring station and one measurement type; each `SensorReading` records a value and time.
- An `Alert` must refer to exactly one sensor reading or one sample result.
- A `ZoneSupply` row records a volume from a reservoir to a zone over a period.
- `WaterBill` stores the rate and readings used for each bill; payment tracking is not included.

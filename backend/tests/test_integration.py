import os
from concurrent.futures import ThreadPoolExecutor
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient

from app.config import Settings
from app.database import Database
from app.errors import DomainError
from app.main import create_app
from app.security import hash_password

pytestmark = pytest.mark.integration


@pytest.fixture(scope="module")
def api():
    socket = os.getenv("WATER_TEST_MYSQL_SOCKET")
    if not socket:
        pytest.skip("Set WATER_TEST_MYSQL_SOCKET to the isolated, already-loaded test MySQL socket")
    if not socket.startswith("/tmp/water-monitoring-"):
        pytest.fail("Integration tests only accept a disposable /tmp/water-monitoring-* socket")
    settings = Settings(
        db_user="root",
        db_password="",
        db_unix_socket=socket,
        db_pool_size=8,
        app_env="test",
        jwt_secret="integration-secret-0123456789-ABCDEFGHIJKLMNOPQRSTUVWXYZ",
        _env_file=None,
    )
    database = Database(settings)
    unique = uuid4().hex[:12]
    admin_name = "test_admin_" + unique
    password = "Strong integration password 123!"
    with database.session() as session:
        existing = session.one(
            "SELECT u.username FROM SystemUser u JOIN Role r ON r.role_id = u.role_id "
            "WHERE r.role_name = 'Administrator' LIMIT 1"
        )
        if existing and not existing["username"].startswith("test_admin_"):
            pytest.fail("Use a freshly loaded disposable MySQL instance for this integration suite")
        if existing:
            admin_name = existing["username"]
        else:
            session.call(
                "sp_create_first_admin",
                (admin_name, f"{admin_name}@example.com", hash_password(password)),
            )
    with TestClient(create_app(settings, database)) as client:
        response = client.post(
            "/api/v1/auth/login", json={"username": admin_name, "password": password}
        )
        assert response.status_code == 200, response.text
        yield client, database, unique, password, response.json()


def test_all_database_flows_and_permissions(api):
    client, database, unique, password, admin = api
    admin_headers = {"Authorization": "Bearer " + admin["access_token"]}

    def request(method, path, payload=None, headers=None, expected=201):
        response = client.request(
            method, "/api/v1" + path, json=payload, headers=headers or admin_headers
        )
        assert response.status_code == expected, (method, path, response.text)
        return response.json()

    def create(path, payload):
        return request("POST", path, payload)["data"]

    def make_account(name, role=None):
        body = {
            "username": name + unique,
            "email": f"{name}{unique}@example.com",
            "password": password,
        }
        if role:
            body["role_name"] = role
            created = create("/employees", body)
        else:
            body.update(consumer_name=name, service_address="123 Main Road")
            created = request("POST", "/auth/register", body)["data"]
        login = request(
            "POST",
            "/auth/login",
            {"username": body["username"], "password": password},
            expected=200,
        )
        return created, {"Authorization": "Bearer " + login["access_token"]}

    operator, operator_headers = make_account("operator", "Operator")
    technician, technician_headers = make_account("technician", "Technician")
    consumer, consumer_headers = make_account("consumer")
    other_consumer, other_headers = make_account("otherconsumer")
    other_technician, other_technician_headers = make_account("othertech", "Technician")
    source = create("/water-sources", {"source_name": "River " + unique, "source_type": "River"})
    plant = create("/treatment-plants", {"plant_name": "Plant " + unique})
    create("/source-plant-links", {**source, **plant})
    reservoir = create(
        "/reservoirs",
        {**plant, "reservoir_name": "Reservoir " + unique, "capacity_volume": "1000.00"},
    )
    zone = create("/zones", {"zone_name": "Zone " + unique, "zone_type": "Residential"})
    create("/reservoir-zone-links", {**reservoir, **zone})
    create(
        "/pipes", {**zone, "pipe_code": "PIPE-" + unique, "material": "PVC", "length_m": "10.50"}
    )
    station = create("/stations", {**zone, "station_name": "Station " + unique})
    measurement = create(
        "/measurement-types", {"measurement_name": "pH " + unique, "unit_name": "pH"}
    )
    sensor = create("/sensors", {**station, **measurement, "serial_number": "SENSOR-" + unique})
    request(
        "PUT", f"/zones/{zone['zone_id']}/operator", {"user_id": operator["user_id"]}, expected=200
    )
    reading = request(
        "POST", "/sensor-readings", {**sensor, "reading_value": "7.2500"}, operator_headers
    )["data"]
    sample = request(
        "POST", "/water-samples", {**station, "sample_code": "SAMPLE-" + unique}, operator_headers
    )["data"]
    result = request(
        "POST",
        "/sample-results",
        {**sample, **measurement, "result_value": "7.3000"},
        operator_headers,
    )["data"]
    alert = request(
        "POST",
        "/alerts",
        {**station, **reading, "severity": "High", "alert_message": "Investigate reading"},
        operator_headers,
    )["data"]
    sample_alert = create(
        "/alerts",
        {**station, **result, "severity": "Medium", "alert_message": "Investigate sample"},
    )
    request(
        "PATCH",
        f"/alerts/{sample_alert['alert_id']}/status",
        {"alert_status": "Resolved"},
        expected=200,
    )
    work_order = create("/work-orders", {**alert, "work_order_title": "Inspect sensor"})
    request(
        "PUT",
        f"/work-orders/{work_order['work_order_id']}/technician",
        {"user_id": technician["user_id"]},
        expected=200,
    )
    request(
        "PATCH",
        f"/work-orders/{work_order['work_order_id']}/status",
        {"work_order_status": "Completed"},
        other_technician_headers,
        expected=403,
    )
    request(
        "PATCH",
        f"/work-orders/{work_order['work_order_id']}/status",
        {"work_order_status": "In Progress"},
        technician_headers,
        expected=200,
    )
    open_orders = request(
        "GET", "/reports/open-work-orders", headers=technician_headers, expected=200
    )
    assert open_orders["data"][0]["work_order_id"] == work_order["work_order_id"]
    technician_dashboard = request("GET", "/dashboard", headers=technician_headers, expected=200)[
        "data"
    ]
    assert [row["work_order_id"] for row in technician_dashboard["work_orders"]] == [
        work_order["work_order_id"]
    ]
    assert (
        request("GET", "/dashboard", headers=other_technician_headers, expected=200)["data"][
            "work_orders"
        ]
        == []
    )
    request(
        "PATCH",
        f"/work-orders/{work_order['work_order_id']}/status",
        {"work_order_status": "Completed"},
        technician_headers,
        expected=200,
    )
    supply = {
        **zone,
        **reservoir,
        "period_start": "2026-01-01T00:00:00Z",
        "period_end": "2026-01-02T00:00:00Z",
        "volume_supplied": "250.00",
    }
    request("POST", "/zone-supplies", supply, operator_headers)
    request(
        "POST",
        "/zone-supplies",
        {**supply, "operator_user_id": operator["user_id"]},
        operator_headers,
        expected=422,
    )
    meter = create(
        "/water-meters", {"consumer_id": consumer["consumer_id"], "meter_number": "METER-" + unique}
    )
    other_meter = create(
        "/water-meters",
        {"consumer_id": other_consumer["consumer_id"], "meter_number": "OTHER-" + unique},
    )
    opening = {**meter, "reading_value": "100.000", "recorded_at": "2026-01-01T00:00:00Z"}
    create("/meter-readings", opening)
    create(
        "/meter-readings",
        {**meter, "reading_value": "125.000", "recorded_at": "2026-02-01T00:00:00Z"},
    )
    request(
        "POST",
        "/meter-readings",
        {**meter, "reading_value": "99.000", "recorded_at": "2026-01-15T00:00:00Z"},
        expected=422,
    )
    tariff = request(
        "PUT", "/tariff", {"rate_per_unit": "2.5000", "currency_code": "pkr"}, expected=200
    )
    assert tariff["data"]["currency_code"] == "PKR"
    bill_payload = {
        **meter,
        "period_start": "2026-01-01T00:00:00Z",
        "period_end": "2026-02-01T00:00:00Z",
    }
    bill = create("/bills", bill_payload)
    assert bill["amount_due"] == "62.50"
    request("POST", "/bills", bill_payload, expected=409)
    request(
        "POST", "/bills", {**bill_payload, "period_start": "2026-01-15T00:00:00Z"}, expected=409
    )
    own_meters = request("GET", "/water-meters", headers=consumer_headers, expected=200)
    assert [row["water_meter_id"] for row in own_meters["data"]] == [meter["water_meter_id"]]
    request(
        "GET",
        f"/water-meters/{other_meter['water_meter_id']}",
        headers=consumer_headers,
        expected=404,
    )
    request(
        "GET",
        f"/reports/consumer-bills?consumer_id={other_consumer['consumer_id']}",
        headers=consumer_headers,
        expected=403,
    )
    request("GET", "/users", headers=consumer_headers, expected=403)
    request("GET", "/reports/consumer-bills", headers=operator_headers, expected=403)
    request(
        "POST",
        "/water-sources",
        {"source_name": "Denied", "source_type": "River"},
        consumer_headers,
        expected=403,
    )
    own_bills = request("GET", "/reports/consumer-bills", headers=consumer_headers, expected=200)
    assert own_bills["data"][0]["amount_due"] == "62.50"
    overview = request("GET", "/dashboard", headers=consumer_headers, expected=200)["data"]
    assert overview["counts"] == {"meters": 1, "bills": 1, "readings": 2}
    assert len(overview["recent_bills"]) == 1
    assert overview["recent_bills"][0]["amount_due"] == "62.50"
    assert [row["water_meter_id"] for row in overview["meters"]] == [meter["water_meter_id"]]
    assert "alerts" not in overview
    assert request("GET", "/dashboard", expected=200)["data"]["counts"]["sources"] > 0
    assert request("GET", "/bills", headers=other_headers, expected=200)["data"] == []
    for report in (
        "sensor-readings",
        "sample-results",
        "alerts",
        "zone-supply",
        "consumer-usage",
        "consumer-bills",
    ):
        assert request("GET", "/reports/" + report, expected=200)["data"]
    request("GET", "/reports/alerts?from_time=2026-02-01&to_time=2026-01-01", expected=422)
    request("GET", "/water-sources?filter_by=source_name&filter_value=1", expected=422)
    request(
        "POST",
        "/water-sources",
        {"source_name": "River " + unique, "source_type": "River"},
        expected=409,
    )
    zones = request("GET", "/zones?limit=1", expected=200)
    assert len(zones["data"]) == 1
    users = request("GET", "/users", expected=200)
    assert all("password_hash" not in row for row in users["data"])
    assert client.get("/health/ready").status_code == 200
    form_login = client.post(
        "/api/v1/auth/token", data={"username": "consumer" + unique, "password": password}
    )
    assert form_login.status_code == 200
    with database.session() as session:
        with pytest.raises(DomainError) as caught:
            session.call(
                "sp_create_first_admin", ("another", "another@example.com", hash_password(password))
            )
        assert caught.value.status_code == 409
    with database.session() as session:
        assert (
            session.one(
                "SELECT COUNT(*) AS total FROM MeterReading WHERE water_meter_id = %s",
                (meter["water_meter_id"],),
            )["total"]
            == 2
        )
        assert (
            session.one(
                "SELECT closed_at FROM MaintenanceWorkOrder WHERE work_order_id = %s",
                (work_order["work_order_id"],),
            )["closed_at"]
            is not None
        )


def test_concurrent_bills_cannot_overlap(api):
    client, database, unique, password, admin = api
    headers = {"Authorization": "Bearer " + admin["access_token"]}
    with database.session() as session:
        consumer = session.one("SELECT consumer_id FROM Consumer ORDER BY consumer_id LIMIT 1")
    response = client.post(
        "/api/v1/water-meters",
        json={"consumer_id": consumer["consumer_id"], "meter_number": "CONCURRENT-" + unique},
        headers=headers,
    )
    assert response.status_code == 201, response.text
    meter_id = response.json()["data"]["water_meter_id"]
    for at, value in [("2026-01-01", "0"), ("2026-02-01", "10")]:
        response = client.post(
            "/api/v1/meter-readings",
            json={"water_meter_id": meter_id, "recorded_at": at, "reading_value": value},
            headers=headers,
        )
        assert response.status_code == 201, response.text
    payload = {"water_meter_id": meter_id, "period_start": "2026-01-01", "period_end": "2026-02-01"}

    def submit(_):
        return client.post("/api/v1/bills", json=payload, headers=headers).status_code

    with ThreadPoolExecutor(max_workers=2) as executor:
        assert sorted(executor.map(submit, range(2))) == [201, 409]


def test_registration_rolls_back_partial_insert(api):
    client, database, unique, password, admin = api
    username = "rollback_" + unique
    email = username + "@example.com"
    with database.session() as session, session.connection.cursor() as cursor:
        cursor.execute(
            "INSERT INTO Consumer (consumer_name, email, service_address) VALUES (%s, %s, %s)",
            ("Existing offline profile", email, "Main Road"),
        )
    response = client.post(
        "/api/v1/auth/register",
        json={
            "username": username,
            "email": email,
            "password": password,
            "consumer_name": "Rollback Test",
            "service_address": "Main Road",
        },
    )
    assert response.status_code == 409, response.text
    with database.session() as session:
        assert (
            session.one("SELECT user_id FROM SystemUser WHERE username = %s", (username,)) is None
        )


def test_disabled_account_cannot_use_issued_token(api):
    client, database, unique, password, admin = api
    username = "disabled_" + unique
    response = client.post(
        "/api/v1/auth/register",
        json={
            "username": username,
            "email": username + "@example.com",
            "password": password,
            "consumer_name": "Disabled Test",
            "service_address": "Main Road",
        },
    )
    assert response.status_code == 201, response.text
    user_id = response.json()["data"]["user_id"]
    login = client.post("/api/v1/auth/login", json={"username": username, "password": password})
    assert login.status_code == 200, login.text
    headers = {"Authorization": "Bearer " + login.json()["access_token"]}
    assert client.get("/api/v1/auth/me", headers=headers).status_code == 200
    with database.session() as session, session.connection.cursor() as cursor:
        cursor.execute(
            "UPDATE SystemUser SET account_status = 'Disabled' WHERE user_id = %s", (user_id,)
        )
    assert client.get("/api/v1/auth/me", headers=headers).status_code == 401
    assert (
        client.post(
            "/api/v1/auth/login", json={"username": username, "password": password}
        ).status_code
        == 401
    )

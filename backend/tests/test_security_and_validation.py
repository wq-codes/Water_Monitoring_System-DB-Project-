from datetime import UTC, datetime, timedelta

import jwt
import pytest
from pydantic import ValidationError

from app.schemas import AlertCreate, BillCreate, ConsumerCreate, SensorReadingCreate, SupplyCreate
from app.security import create_token, hash_password, read_token, verify_password


def test_passwords_are_hashed_and_spaces_preserved():
    password = "  correct horse battery  "
    encoded = hash_password(password)
    assert encoded.startswith("$argon2id$")
    assert verify_password(password, encoded)
    assert not verify_password(password.strip(), encoded)
    assert not verify_password(password, "invalid-hash")
    account = ConsumerCreate(
        username=" Consumer ",
        email="CONSUMER@example.com",
        password=password,
        consumer_name=" Consumer Name ",
        service_address=" Main Road ",
    )
    assert account.password.get_secret_value() == password
    assert account.username == "consumer"
    assert account.consumer_name == "Consumer Name"


def test_token_expiry_and_signature(settings):
    token = create_token(1, settings)
    assert read_token(token, settings) == 1
    with pytest.raises(jwt.InvalidTokenError):
        read_token(token + "invalid", settings)
    payload = jwt.decode(token, options={"verify_signature": False})
    payload["exp"] = datetime.now(UTC) - timedelta(seconds=1)
    expired = jwt.encode(payload, settings.jwt_secret.get_secret_value(), algorithm="HS256")
    with pytest.raises(jwt.ExpiredSignatureError):
        read_token(expired, settings)
    payload["exp"] = datetime.now(UTC) + timedelta(minutes=1)
    payload["aud"] = "some-other-app"
    wrong_audience = jwt.encode(payload, settings.jwt_secret.get_secret_value(), algorithm="HS256")
    with pytest.raises(jwt.InvalidAudienceError):
        read_token(wrong_audience, settings)


@pytest.mark.parametrize("reading", ["NaN", "Infinity", "1.00001", "10000000000"])
def test_invalid_decimal_precision_is_rejected(reading):
    with pytest.raises(ValidationError):
        SensorReadingCreate(sensor_id=1, reading_value=reading)


def test_timestamps_convert_to_utc_and_reject_precision_loss():
    reading = SensorReadingCreate(
        sensor_id=1, reading_value="7.5", recorded_at="2026-01-01T05:00:00+05:00"
    )
    assert reading.recorded_at == datetime(2026, 1, 1)
    with pytest.raises(ValidationError):
        SensorReadingCreate(
            sensor_id=1, reading_value="7.5", recorded_at="2026-01-01T00:00:00.123Z"
        )


def test_period_rules_follow_database():
    data = {"period_start": "2026-01-01", "period_end": "2026-01-01"}
    SupplyCreate(zone_id=1, reservoir_id=1, volume_supplied="0", **data)
    with pytest.raises(ValidationError):
        BillCreate(water_meter_id=1, **data)


@pytest.mark.parametrize("sources", [{}, {"sensor_reading_id": 1, "sample_result_id": 1}])
def test_alert_requires_exactly_one_source(sources):
    with pytest.raises(ValidationError):
        AlertCreate(station_id=1, severity="High", alert_message="Test", **sources)


def test_live_health_does_not_need_database(client):
    response = client.get("/health/live")
    assert response.status_code == 200
    assert response.headers["X-Request-ID"]
    assert response.headers["Cache-Control"] == "no-store"


def test_unauthenticated_requests_rejected(client):
    assert client.get("/api/v1/water-sources").status_code == 401


def test_validation_does_not_echo_password(client):
    password = "sensitive-short"
    response = client.post("/api/v1/auth/register", json={"password": password})
    assert response.status_code == 422
    assert password not in response.text
    assert response.json()["error"]["code"] == "validation_error"


def test_react_cors_uses_explicit_origin(client):
    headers = {
        "Origin": "http://localhost:5173",
        "Access-Control-Request-Method": "POST",
        "Access-Control-Request-Headers": "Authorization,Content-Type",
    }
    response = client.options("/api/v1/auth/login", headers=headers)
    assert response.headers["access-control-allow-origin"] == "http://localhost:5173"
    headers["Origin"] = "https://untrusted.example"
    response = client.options("/api/v1/auth/login", headers=headers)
    assert "access-control-allow-origin" not in response.headers

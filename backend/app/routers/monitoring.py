from typing import Annotated

from fastapi import APIRouter, Path

from app.dependencies import OperatorDep, SessionDep, call_one, require_station_access
from app.errors import DomainError
from app.schemas import (
    AlertCreate,
    AlertStatusUpdate,
    DataResponse,
    SampleCreate,
    SampleResultCreate,
    SensorReadingCreate,
)

router = APIRouter(tags=["Monitoring"])


@router.post("/sensor-readings", response_model=DataResponse, status_code=201)
def add_reading(payload: SensorReadingCreate, session: SessionDep, user: OperatorDep):
    sensor = session.one("SELECT station_id FROM Sensor WHERE sensor_id = %s", (payload.sensor_id,))
    if not sensor:
        raise DomainError("Sensor not found", 404, "not_found")
    require_station_access(session, user, sensor["station_id"])
    return call_one(
        session,
        "sp_add_sensor_reading",
        payload.sensor_id,
        payload.reading_value,
        payload.recorded_at,
    )


@router.post("/water-samples", response_model=DataResponse, status_code=201)
def add_sample(payload: SampleCreate, session: SessionDep, user: OperatorDep):
    require_station_access(session, user, payload.station_id)
    return call_one(
        session,
        "sp_create_water_sample",
        payload.station_id,
        user.user_id,
        payload.sample_code,
        payload.collected_at,
    )


@router.post("/sample-results", response_model=DataResponse, status_code=201)
def add_sample_result(payload: SampleResultCreate, session: SessionDep, user: OperatorDep):
    sample = session.one(
        "SELECT station_id FROM WaterSample WHERE water_sample_id = %s", (payload.water_sample_id,)
    )
    if not sample:
        raise DomainError("Water sample not found", 404, "not_found")
    require_station_access(session, user, sample["station_id"])
    return call_one(
        session,
        "sp_add_sample_result",
        payload.water_sample_id,
        payload.measurement_type_id,
        payload.result_value,
        payload.tested_at,
    )


@router.post("/alerts", response_model=DataResponse, status_code=201)
def create_alert(payload: AlertCreate, session: SessionDep, user: OperatorDep):
    require_station_access(session, user, payload.station_id)
    return call_one(
        session,
        "sp_create_alert",
        payload.station_id,
        payload.sensor_reading_id,
        payload.sample_result_id,
        payload.severity,
        payload.alert_message,
    )


@router.patch("/alerts/{alert_id}/status", response_model=DataResponse)
def update_alert(
    alert_id: Annotated[int, Path(gt=0, le=18446744073709551615)],
    payload: AlertStatusUpdate,
    session: SessionDep,
    user: OperatorDep,
):
    alert = session.one("SELECT station_id FROM Alert WHERE alert_id = %s", (alert_id,))
    if not alert:
        raise DomainError("Alert not found", 404, "not_found")
    require_station_access(session, user, alert["station_id"])
    return call_one(session, "sp_update_alert_status", alert_id, payload.alert_status)

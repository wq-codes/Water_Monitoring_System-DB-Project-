from fastapi import APIRouter

from app.dependencies import AdminDep, SessionDep, UserDep, call_one
from app.errors import DomainError
from app.schemas import BillCreate, DataResponse, MeterCreate, MeterReadingCreate, TariffUpdate

router = APIRouter(tags=["Meters and billing"])


@router.post("/water-meters", response_model=DataResponse, status_code=201)
def add_meter(payload: MeterCreate, session: SessionDep, user: AdminDep):
    return call_one(
        session,
        "sp_add_water_meter",
        payload.consumer_id,
        payload.meter_number,
        payload.installed_on,
    )


@router.post("/meter-readings", response_model=DataResponse, status_code=201)
def add_meter_reading(payload: MeterReadingCreate, session: SessionDep, user: AdminDep):
    session.lock("meter", payload.water_meter_id)
    return call_one(
        session,
        "sp_add_meter_reading",
        payload.water_meter_id,
        payload.reading_value,
        payload.recorded_at,
    )


@router.get("/tariff", response_model=DataResponse)
def get_tariff(session: SessionDep, user: UserDep):
    row = session.one(
        "SELECT tariff_id, rate_per_unit, currency_code, updated_at FROM WaterTariff WHERE tariff_id = 1"
    )
    if not row:
        raise DomainError("Water tariff has not been configured", 404, "not_found")
    return {"data": row}


@router.put("/tariff", response_model=DataResponse)
def set_tariff(payload: TariffUpdate, session: SessionDep, user: AdminDep):
    return call_one(session, "sp_set_water_tariff", payload.rate_per_unit, payload.currency_code)


@router.post("/bills", response_model=DataResponse, status_code=201)
def generate_bill(payload: BillCreate, session: SessionDep, user: AdminDep):
    session.lock("meter", payload.water_meter_id)
    return call_one(
        session,
        "sp_generate_consumer_bill",
        payload.water_meter_id,
        payload.period_start,
        payload.period_end,
    )

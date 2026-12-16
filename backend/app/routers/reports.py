from typing import Annotated

from fastapi import APIRouter, HTTPException, Query

from app.dependencies import (
    SessionDep,
    StaffDep,
    UserDep,
    consumer_scope,
    page,
)
from app.schemas import (
    AlertReportFilters,
    ConsumerReportFilters,
    PageResponse,
    SampleReportFilters,
    SensorReportFilters,
    TimeFilters,
    ZoneReportFilters,
)

router = APIRouter(prefix="/reports", tags=["Reports"])


@router.get("/sensor-readings", response_model=PageResponse)
def sensor_report(
    filters: Annotated[SensorReportFilters, Query()], session: SessionDep, user: StaffDep
):
    rows = session.call(
        "sp_report_sensor_readings", (filters.station_id, filters.from_time, filters.to_time)
    )
    return page(rows, filters.limit, filters.offset)


@router.get("/sample-results", response_model=PageResponse)
def sample_report(
    filters: Annotated[SampleReportFilters, Query()], session: SessionDep, user: StaffDep
):
    rows = session.call(
        "sp_report_sample_results",
        (filters.station_id, filters.measurement_type_id, filters.from_time, filters.to_time),
    )
    return page(rows, filters.limit, filters.offset)


@router.get("/alerts", response_model=PageResponse)
def alert_report(
    filters: Annotated[AlertReportFilters, Query()], session: SessionDep, user: StaffDep
):
    rows = session.call(
        "sp_report_alerts",
        (
            filters.alert_status,
            filters.severity,
            filters.station_id,
            filters.from_time,
            filters.to_time,
        ),
    )
    return page(rows, filters.limit, filters.offset)


@router.get("/zone-supply", response_model=PageResponse)
def supply_report(
    filters: Annotated[ZoneReportFilters, Query()], session: SessionDep, user: StaffDep
):
    rows = session.call(
        "sp_report_zone_supply", (filters.zone_id, filters.from_time, filters.to_time)
    )
    return page(rows, filters.limit, filters.offset)


def consumer_report(procedure: str, filters: ConsumerReportFilters, session, user):
    if user.role_name not in {"Administrator", "Consumer"}:
        raise HTTPException(403, "Administrator or account owner access is required")
    consumer_id = consumer_scope(user, filters.consumer_id)
    rows = session.call(procedure, (consumer_id, filters.from_time, filters.to_time))
    return page(rows, filters.limit, filters.offset)


@router.get("/consumer-usage", response_model=PageResponse)
def usage_report(
    filters: Annotated[ConsumerReportFilters, Query()], session: SessionDep, user: UserDep
):
    return consumer_report("sp_report_consumer_usage", filters, session, user)


@router.get("/consumer-bills", response_model=PageResponse)
def bills_report(
    filters: Annotated[ConsumerReportFilters, Query()], session: SessionDep, user: UserDep
):
    return consumer_report("sp_report_consumer_bills", filters, session, user)


@router.get("/open-work-orders", response_model=PageResponse)
def open_work_orders(filters: Annotated[TimeFilters, Query()], session: SessionDep, user: StaffDep):
    conditions = []
    params = []
    if user.role_name == "Technician":
        conditions.append("wo.assigned_user_id = %s")
        params.append(user.user_id)
    if filters.from_time:
        conditions.append("v.opened_at >= %s")
        params.append(filters.from_time)
    if filters.to_time:
        conditions.append("v.opened_at <= %s")
        params.append(filters.to_time)
    where = " WHERE " + " AND ".join(conditions) if conditions else ""
    rows = session.query(
        "SELECT v.* FROM vw_open_work_orders AS v "
        "JOIN MaintenanceWorkOrder AS wo ON wo.work_order_id = v.work_order_id"
        + where
        + " ORDER BY v.opened_at DESC, v.work_order_id DESC LIMIT %s OFFSET %s",
        (*params, filters.limit + 1, filters.offset),
    )
    return page(rows, filters.limit, filters.offset, already_sliced=True)

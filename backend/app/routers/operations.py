from typing import Annotated

from fastapi import APIRouter, HTTPException, Path

from app.dependencies import (
    AdminDep,
    MaintenanceDep,
    OperatorDep,
    SessionDep,
    call_one,
    require_station_access,
)
from app.errors import DomainError
from app.schemas import (
    DataResponse,
    SupplyCreate,
    UserAssignment,
    WorkOrderCreate,
    WorkOrderStatusUpdate,
)

router = APIRouter(tags=["Supply and maintenance"])


@router.put("/zones/{zone_id}/operator", response_model=DataResponse)
def assign_operator(
    zone_id: Annotated[int, Path(gt=0, le=4294967295)],
    payload: UserAssignment,
    session: SessionDep,
    user: AdminDep,
):
    session.lock("zone", zone_id)
    return call_one(session, "sp_assign_operator_to_zone", zone_id, payload.user_id)


@router.post("/zone-supplies", response_model=DataResponse, status_code=201)
def add_supply(payload: SupplyCreate, session: SessionDep, user: OperatorDep):
    zone = session.lock("zone", payload.zone_id)
    if user.role_name != "Operator" or zone["operator_user_id"] != user.user_id:
        raise HTTPException(403, "Supply must be submitted by the zone's assigned Operator")
    return call_one(
        session,
        "sp_add_zone_supply",
        payload.zone_id,
        payload.reservoir_id,
        user.user_id,
        payload.period_start,
        payload.period_end,
        payload.volume_supplied,
    )


@router.post("/work-orders", response_model=DataResponse, status_code=201)
def create_work_order(payload: WorkOrderCreate, session: SessionDep, user: OperatorDep):
    alert = session.one("SELECT station_id FROM Alert WHERE alert_id = %s", (payload.alert_id,))
    if not alert:
        raise DomainError("Alert not found", 404, "not_found")
    require_station_access(session, user, alert["station_id"])
    return call_one(
        session,
        "sp_create_work_order",
        payload.alert_id,
        payload.work_order_title,
        payload.work_order_details,
    )


@router.put("/work-orders/{work_order_id}/technician", response_model=DataResponse)
def assign_technician(
    work_order_id: Annotated[int, Path(gt=0, le=18446744073709551615)],
    payload: UserAssignment,
    session: SessionDep,
    user: AdminDep,
):
    session.lock("work_order", work_order_id)
    return call_one(session, "sp_assign_technician_to_work_order", work_order_id, payload.user_id)


@router.patch("/work-orders/{work_order_id}/status", response_model=DataResponse)
def update_work_order(
    work_order_id: Annotated[int, Path(gt=0, le=18446744073709551615)],
    payload: WorkOrderStatusUpdate,
    session: SessionDep,
    user: MaintenanceDep,
):
    work_order = session.lock("work_order", work_order_id)
    if user.role_name == "Technician" and work_order["assigned_user_id"] != user.user_id:
        raise HTTPException(403, "You can only update work orders assigned to you")
    return call_one(
        session, "sp_update_work_order_status", work_order_id, payload.work_order_status
    )

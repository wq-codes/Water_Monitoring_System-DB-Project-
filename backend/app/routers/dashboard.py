from fastapi import APIRouter

from app.dependencies import SessionDep, UserDep, consumer_scope
from app.schemas import DataResponse

router = APIRouter(tags=["Overview"])


@router.get("/dashboard", response_model=DataResponse)
def dashboard(session: SessionDep, user: UserDep):
    if user.role_name == "Consumer":
        consumer_id = consumer_scope(user, None)
        counts = session.one(
            "SELECT (SELECT COUNT(*) FROM WaterMeter WHERE consumer_id = %s) AS meters, "
            "(SELECT COUNT(*) FROM WaterBill WHERE consumer_id = %s) AS bills, "
            "(SELECT COUNT(*) FROM MeterReading mr JOIN WaterMeter wm "
            "ON wm.water_meter_id = mr.water_meter_id WHERE wm.consumer_id = %s) AS readings",
            (consumer_id, consumer_id, consumer_id),
        )
        recent = session.query(
            "SELECT bill_id, period_start, period_end, usage_units, amount_due, currency_code "
            "FROM WaterBill WHERE consumer_id = %s ORDER BY period_end DESC, bill_id DESC LIMIT 6",
            (consumer_id,),
        )
        meters = session.query(
            "SELECT * FROM vw_latest_meter_reading WHERE consumer_id = %s "
            "ORDER BY water_meter_id LIMIT 6",
            (consumer_id,),
        )
        return {"data": {"counts": counts, "recent_bills": recent, "meters": meters}}

    counts = session.one(
        "SELECT (SELECT COUNT(*) FROM DistributionZone) AS zones, "
        "(SELECT COUNT(*) FROM WaterSource) AS sources, "
        "(SELECT COUNT(*) FROM Sensor WHERE sensor_status = 'Active') AS sensors, "
        "(SELECT COUNT(*) FROM Alert WHERE alert_status <> 'Resolved') AS alerts"
    )
    supply = session.call("sp_report_zone_supply", (None, None, None))
    alerts = session.query(
        "SELECT a.alert_id, a.alert_message, a.severity, a.alert_status, a.created_at, "
        "st.station_name FROM Alert a JOIN MonitoringStation st ON st.station_id = a.station_id "
        "WHERE a.alert_status <> 'Resolved' ORDER BY a.created_at DESC, a.alert_id DESC LIMIT 5"
    )
    assigned = " AND wo.assigned_user_id = %s" if user.role_name == "Technician" else ""
    orders = session.query(
        "SELECT wo.work_order_id, wo.work_order_title, wo.work_order_status, u.username "
        "AS assigned_username FROM MaintenanceWorkOrder wo LEFT JOIN SystemUser u "
        "ON u.user_id = wo.assigned_user_id "
        "WHERE wo.work_order_status IN ('Open', 'In Progress')"
        + assigned
        + " ORDER BY wo.opened_at DESC, wo.work_order_id DESC LIMIT 4",
        (user.user_id,) if assigned else (),
    )
    return {"data": {"counts": counts, "supply": supply, "alerts": alerts, "work_orders": orders}}

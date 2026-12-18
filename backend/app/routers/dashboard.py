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
        "(SELECT COUNT(*) FROM DistributionZone WHERE operator_user_id IS NOT NULL) "
        "AS assigned_operator_zones, "
        "(SELECT COUNT(*) FROM WaterSource) AS sources, "
        "(SELECT COUNT(DISTINCT water_source_id) FROM PlantSource) AS connected_sources, "
        "(SELECT COUNT(*) FROM Sensor) AS total_sensors, "
        "(SELECT COUNT(*) FROM Sensor WHERE sensor_status = 'Active') AS sensors, "
        "(SELECT COUNT(*) FROM Sensor WHERE sensor_status = 'Inactive') AS inactive_sensors, "
        "(SELECT COUNT(*) FROM Sensor WHERE sensor_status = 'Needs Repair') AS sensors_needing_repair, "
        "(SELECT COUNT(*) FROM Alert WHERE alert_status <> 'Resolved') AS alerts"
    )
    supply = session.call("sp_report_zone_supply", (None, None, None))
    alert_severity = session.query(
        "SELECT severity, COUNT(*) AS alert_count FROM Alert "
        "WHERE alert_status <> 'Resolved' GROUP BY severity"
    )
    latest_times = session.one(
        "SELECT (SELECT MAX(recorded_at) FROM SensorReading) AS latest_sensor_reading_at, "
        "(SELECT MAX(created_at) FROM Alert) AS latest_alert_at, "
        "(SELECT MAX(period_end) FROM ZoneSupply) AS latest_supply_period_end"
    )
    sensor_activity = session.query(
        "SELECT DATE(recorded_at) AS activity_day, COUNT(*) AS reading_count "
        "FROM SensorReading WHERE recorded_at >= DATE_SUB(CURDATE(), INTERVAL 13 DAY) "
        "AND recorded_at < DATE_ADD(CURDATE(), INTERVAL 1 DAY) "
        "GROUP BY DATE(recorded_at) ORDER BY activity_day"
    )
    supply_history = session.query(
        "SELECT DATE_SUB(DATE(period_end), INTERVAL WEEKDAY(period_end) DAY) AS week_start, "
        "COUNT(*) AS supply_record_count, SUM(volume_supplied) AS total_volume_supplied "
        "FROM ZoneSupply WHERE period_end >= DATE_SUB(CURDATE(), INTERVAL 77 DAY) "
        "AND period_end < DATE_ADD(CURDATE(), INTERVAL 1 DAY) "
        "GROUP BY YEARWEEK(period_end, 3), DATE_SUB(DATE(period_end), INTERVAL WEEKDAY(period_end) DAY) "
        "ORDER BY week_start"
    )
    supply_activity_comparison = session.one(
        "SELECT COUNT(CASE WHEN period_end >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) THEN 1 END) "
        "AS recent_records, COALESCE(SUM(CASE WHEN period_end >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) "
        "THEN volume_supplied END), 0) AS recent_volume, "
        "COUNT(CASE WHEN period_end < DATE_SUB(CURDATE(), INTERVAL 6 DAY) "
        "AND period_end >= DATE_SUB(CURDATE(), INTERVAL 13 DAY) THEN 1 END) AS previous_records, "
        "COALESCE(SUM(CASE WHEN period_end < DATE_SUB(CURDATE(), INTERVAL 6 DAY) "
        "AND period_end >= DATE_SUB(CURDATE(), INTERVAL 13 DAY) THEN volume_supplied END), 0) "
        "AS previous_volume FROM ZoneSupply WHERE period_end >= DATE_SUB(CURDATE(), INTERVAL 13 DAY) "
        "AND period_end < DATE_ADD(CURDATE(), INTERVAL 1 DAY)"
    )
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
    return {
        "data": {
            "counts": counts,
            "supply": supply,
            "alerts": alerts,
            "work_orders": orders,
            "alert_severity": alert_severity,
            "latest_times": latest_times,
            "sensor_activity": sensor_activity,
            "supply_history": supply_history,
            "supply_activity_comparison": supply_activity_comparison,
        }
    }

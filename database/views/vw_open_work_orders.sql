-- Show work orders that are still open, with their alert and assigned employee.
USE water_monitoring;

CREATE OR REPLACE VIEW vw_open_work_orders AS
SELECT
    wo.work_order_id,
    wo.work_order_title,
    wo.work_order_status,
    wo.opened_at,
    a.alert_id,
    a.severity,
    st.station_name,
    u.username AS assigned_username
FROM MaintenanceWorkOrder AS wo
JOIN Alert AS a ON a.alert_id = wo.alert_id
JOIN MonitoringStation AS st ON st.station_id = a.station_id
LEFT JOIN SystemUser AS u ON u.user_id = wo.assigned_user_id
WHERE wo.work_order_status IN ('Open', 'In Progress');

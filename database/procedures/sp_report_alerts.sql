-- Return alerts for optional status, severity, station, and date filters.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_report_alerts;
DELIMITER $$
CREATE PROCEDURE sp_report_alerts(
    IN p_alert_status VARCHAR(20),
    IN p_severity VARCHAR(20),
    IN p_station_id INT UNSIGNED,
    IN p_from_time DATETIME,
    IN p_to_time DATETIME
)
BEGIN
    -- Show the alert and the station where it was raised.
    SELECT
        a.alert_id,
        a.created_at,
        a.severity,
        a.alert_status,
        a.alert_message,
        a.sensor_reading_id,
        a.sample_result_id,
        st.station_name,
        a.resolved_at
    FROM Alert AS a
    JOIN MonitoringStation AS st ON st.station_id = a.station_id
    WHERE (p_alert_status IS NULL OR a.alert_status = p_alert_status)
      AND (p_severity IS NULL OR a.severity = p_severity)
      AND (p_station_id IS NULL OR a.station_id = p_station_id)
      AND (p_from_time IS NULL OR a.created_at >= p_from_time)
      AND (p_to_time IS NULL OR a.created_at <= p_to_time)
    ORDER BY a.created_at DESC;
END$$
DELIMITER ;

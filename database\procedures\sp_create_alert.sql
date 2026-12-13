-- Create an alert linked to a reading or sample result.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_create_alert;
DELIMITER $$
CREATE PROCEDURE sp_create_alert(
    IN p_station_id INT UNSIGNED,
    IN p_sensor_reading_id BIGINT UNSIGNED,
    IN p_sample_result_id BIGINT UNSIGNED,
    IN p_severity VARCHAR(20),
    IN p_alert_message VARCHAR(500)
)
BEGIN
    -- The table check constraint requires exactly one alert source.
    INSERT INTO Alert (station_id, sensor_reading_id, sample_result_id, severity, alert_message)
    VALUES (p_station_id, p_sensor_reading_id, p_sample_result_id, TRIM(p_severity), TRIM(p_alert_message));

    SELECT LAST_INSERT_ID() AS alert_id;
END$$
DELIMITER ;

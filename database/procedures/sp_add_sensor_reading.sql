-- Add one sensor reading submitted by the frontend.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_sensor_reading;
DELIMITER $$
CREATE PROCEDURE sp_add_sensor_reading(
    IN p_sensor_id INT UNSIGNED,
    IN p_reading_value DECIMAL(14, 4),
    IN p_recorded_at DATETIME
)
BEGIN
    -- Use the supplied time, or the current time if it is empty.
    INSERT INTO SensorReading (sensor_id, reading_value, recorded_at)
    VALUES (p_sensor_id, p_reading_value, IFNULL(p_recorded_at, NOW()));

    SELECT LAST_INSERT_ID() AS sensor_reading_id;
END$$
DELIMITER ;

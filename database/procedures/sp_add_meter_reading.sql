-- Add one meter reading submitted by an authorized employee.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_meter_reading;
DELIMITER $$
CREATE PROCEDURE sp_add_meter_reading(
    IN p_water_meter_id INT UNSIGNED,
    IN p_reading_value DECIMAL(14, 3),
    IN p_recorded_at DATETIME
)
BEGIN
    -- Use the supplied time, or the current time if it is empty.
    INSERT INTO MeterReading (water_meter_id, reading_value, recorded_at)
    VALUES (p_water_meter_id, p_reading_value, IFNULL(p_recorded_at, NOW()));

    SELECT LAST_INSERT_ID() AS meter_reading_id;
END$$
DELIMITER ;

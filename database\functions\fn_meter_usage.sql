-- Calculate usage from two cumulative meter readings.
USE water_monitoring;

DROP FUNCTION IF EXISTS fn_meter_usage;
DELIMITER $$
CREATE FUNCTION fn_meter_usage(current_reading DECIMAL(14, 3), previous_reading DECIMAL(14, 3))
RETURNS DECIMAL(14, 3)
DETERMINISTIC
NO SQL
BEGIN
    -- Subtract the earlier cumulative reading from the current reading.
    RETURN current_reading - previous_reading;
END$$
DELIMITER ;

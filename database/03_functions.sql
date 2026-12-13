-- Select the project database before creating stored functions.
USE water_monitoring;

-- Allow this function to be recreated when the setup is run again.
DROP FUNCTION IF EXISTS fn_meter_usage;

DELIMITER $$

-- Calculate usage from two cumulative meter readings.
CREATE FUNCTION fn_meter_usage(current_reading DECIMAL(14, 3), previous_reading DECIMAL(14, 3))
RETURNS DECIMAL(14, 3)
DETERMINISTIC
NO SQL
BEGIN
    IF current_reading IS NULL OR previous_reading IS NULL THEN
        RETURN NULL;
    END IF;

    RETURN current_reading - previous_reading;
END$$

DELIMITER ;

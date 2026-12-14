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
    DECLARE v_previous_value DECIMAL(14, 3) DEFAULT NULL;
    DECLARE v_next_value DECIMAL(14, 3) DEFAULT NULL;
    DECLARE v_recorded_at DATETIME;

    -- Use the supplied time, or the current time if it is empty.
    SET v_recorded_at = IFNULL(p_recorded_at, NOW());

    -- Find the previous reading so a cumulative meter value cannot move backwards.
    SET v_previous_value = (
        SELECT mr.reading_value
        FROM MeterReading AS mr
        WHERE mr.water_meter_id = p_water_meter_id
          AND mr.recorded_at < v_recorded_at
        ORDER BY mr.recorded_at DESC
        LIMIT 1
    );

    -- Also check the next reading if a backdated reading is being entered.
    SET v_next_value = (
        SELECT mr.reading_value
        FROM MeterReading AS mr
        WHERE mr.water_meter_id = p_water_meter_id
          AND mr.recorded_at > v_recorded_at
        ORDER BY mr.recorded_at
        LIMIT 1
    );

    IF (v_previous_value IS NOT NULL AND p_reading_value < v_previous_value)
       OR (v_next_value IS NOT NULL AND p_reading_value > v_next_value) THEN
        SELECT 'Reading does not fit the meter reading order' AS result;
    ELSE
        INSERT INTO MeterReading (water_meter_id, reading_value, recorded_at)
        VALUES (p_water_meter_id, p_reading_value, v_recorded_at);

        SELECT LAST_INSERT_ID() AS meter_reading_id;
    END IF;
END$$
DELIMITER ;

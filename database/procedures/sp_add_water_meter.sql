-- Assign a new meter to a consumer.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_water_meter;
DELIMITER $$
CREATE PROCEDURE sp_add_water_meter(
    IN p_consumer_id INT UNSIGNED,
    IN p_meter_number VARCHAR(100),
    IN p_installed_on DATE
)
BEGIN
    -- New meters use the Active status defined by the table default.
    INSERT INTO WaterMeter (consumer_id, meter_number, installed_on)
    VALUES (p_consumer_id, TRIM(p_meter_number), p_installed_on);

    SELECT LAST_INSERT_ID() AS water_meter_id;
END$$
DELIMITER ;

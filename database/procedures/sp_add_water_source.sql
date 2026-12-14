-- Add a water source to the system.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_water_source;
DELIMITER $$
CREATE PROCEDURE sp_add_water_source(
    IN p_source_name VARCHAR(120),
    IN p_source_type VARCHAR(50),
    IN p_location_description VARCHAR(255)
)
BEGIN
    INSERT INTO WaterSource (source_name, source_type, location_description)
    VALUES (TRIM(p_source_name), TRIM(p_source_type), p_location_description);

    SELECT LAST_INSERT_ID() AS water_source_id;
END$$
DELIMITER ;

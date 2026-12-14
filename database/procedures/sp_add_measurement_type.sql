-- Add a measurement type and its unit.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_measurement_type;
DELIMITER $$
CREATE PROCEDURE sp_add_measurement_type(
    IN p_measurement_name VARCHAR(100),
    IN p_unit_name VARCHAR(40)
)
BEGIN
    INSERT INTO MeasurementType (measurement_name, unit_name)
    VALUES (TRIM(p_measurement_name), TRIM(p_unit_name));

    SELECT LAST_INSERT_ID() AS measurement_type_id;
END$$
DELIMITER ;

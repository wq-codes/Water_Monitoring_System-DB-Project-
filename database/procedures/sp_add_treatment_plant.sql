-- Add a treatment plant to the system.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_treatment_plant;
DELIMITER $$
CREATE PROCEDURE sp_add_treatment_plant(
    IN p_plant_name VARCHAR(120),
    IN p_location_description VARCHAR(255)
)
BEGIN
    INSERT INTO TreatmentPlant (plant_name, location_description)
    VALUES (TRIM(p_plant_name), p_location_description);

    SELECT LAST_INSERT_ID() AS treatment_plant_id;
END$$
DELIMITER ;

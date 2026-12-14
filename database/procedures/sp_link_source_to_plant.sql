-- Link a water source to a treatment plant.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_link_source_to_plant;
DELIMITER $$
CREATE PROCEDURE sp_link_source_to_plant(
    IN p_water_source_id INT UNSIGNED,
    IN p_treatment_plant_id INT UNSIGNED,
    IN p_connected_on DATE
)
BEGIN
    INSERT INTO PlantSource (water_source_id, treatment_plant_id, connected_on)
    VALUES (p_water_source_id, p_treatment_plant_id, p_connected_on);

    SELECT 'Source linked to plant' AS result;
END$$
DELIMITER ;

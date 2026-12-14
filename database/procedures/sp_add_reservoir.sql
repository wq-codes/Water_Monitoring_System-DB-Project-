-- Add a reservoir to a treatment plant.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_reservoir;
DELIMITER $$
CREATE PROCEDURE sp_add_reservoir(
    IN p_treatment_plant_id INT UNSIGNED,
    IN p_reservoir_name VARCHAR(120),
    IN p_capacity_volume DECIMAL(14, 2)
)
BEGIN
    INSERT INTO Reservoir (treatment_plant_id, reservoir_name, capacity_volume)
    VALUES (p_treatment_plant_id, TRIM(p_reservoir_name), p_capacity_volume);

    SELECT LAST_INSERT_ID() AS reservoir_id;
END$$
DELIMITER ;

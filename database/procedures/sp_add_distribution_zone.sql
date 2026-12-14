-- Add a distribution zone. Assign its Operator separately.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_distribution_zone;
DELIMITER $$
CREATE PROCEDURE sp_add_distribution_zone(
    IN p_zone_name VARCHAR(100),
    IN p_zone_type VARCHAR(50),
    IN p_location_description VARCHAR(255)
)
BEGIN
    INSERT INTO DistributionZone (zone_name, zone_type, location_description)
    VALUES (TRIM(p_zone_name), TRIM(p_zone_type), p_location_description);

    SELECT LAST_INSERT_ID() AS zone_id;
END$$
DELIMITER ;

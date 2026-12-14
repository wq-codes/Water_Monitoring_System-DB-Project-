-- Link a reservoir to a zone it can supply.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_link_reservoir_to_zone;
DELIMITER $$
CREATE PROCEDURE sp_link_reservoir_to_zone(
    IN p_reservoir_id INT UNSIGNED,
    IN p_zone_id INT UNSIGNED
)
BEGIN
    INSERT INTO ReservoirZone (reservoir_id, zone_id)
    VALUES (p_reservoir_id, p_zone_id);

    SELECT 'Reservoir linked to zone' AS result;
END$$
DELIMITER ;

-- Add a monitoring station in an optional distribution zone.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_monitoring_station;
DELIMITER $$
CREATE PROCEDURE sp_add_monitoring_station(
    IN p_zone_id INT UNSIGNED,
    IN p_station_name VARCHAR(120),
    IN p_location_description VARCHAR(255)
)
BEGIN
    INSERT INTO MonitoringStation (zone_id, station_name, location_description)
    VALUES (p_zone_id, TRIM(p_station_name), p_location_description);

    SELECT LAST_INSERT_ID() AS station_id;
END$$
DELIMITER ;

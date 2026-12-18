USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_delete_distribution_zone;
DELIMITER //
CREATE PROCEDURE sp_delete_distribution_zone(IN p_zone_id INT UNSIGNED)
BEGIN
    DECLARE v_zone_id INT UNSIGNED DEFAULT NULL;
    DECLARE v_reservoir_links INT UNSIGNED DEFAULT 0;
    DECLARE v_pipes INT UNSIGNED DEFAULT 0;
    DECLARE v_stations INT UNSIGNED DEFAULT 0;
    DECLARE v_supply_records INT UNSIGNED DEFAULT 0;
    DECLARE v_dependencies VARCHAR(1000) DEFAULT '';

    SELECT zone_id INTO v_zone_id
    FROM DistributionZone
    WHERE zone_id = p_zone_id
    FOR UPDATE;

    IF v_zone_id IS NULL THEN
        SELECT 'Distribution zone not found' AS result;
    ELSE
        SELECT COUNT(*) INTO v_reservoir_links
        FROM ReservoirZone
        WHERE zone_id = p_zone_id;
        SELECT COUNT(*) INTO v_pipes
        FROM PipeSegment
        WHERE zone_id = p_zone_id;
        SELECT COUNT(*) INTO v_stations
        FROM MonitoringStation
        WHERE zone_id = p_zone_id;
        SELECT COUNT(*) INTO v_supply_records
        FROM ZoneSupply
        WHERE zone_id = p_zone_id;

        SET v_dependencies = CONCAT_WS(
            ', ',
            IF(v_reservoir_links > 0, CONCAT(v_reservoir_links, ' reservoir connection(s)'), NULL),
            IF(v_pipes > 0, CONCAT(v_pipes, ' pipeline(s)'), NULL),
            IF(v_stations > 0, CONCAT(v_stations, ' monitoring station(s)'), NULL),
            IF(v_supply_records > 0, CONCAT(v_supply_records, ' water supply record(s)'), NULL)
        );

        IF v_dependencies <> '' THEN
            SELECT CONCAT(
                'Cannot delete distribution zone: ', v_dependencies,
                ' still depend on it. Remove or reassign those records first.'
            ) AS result;
        ELSE
            DELETE FROM DistributionZone WHERE zone_id = p_zone_id;
            SELECT 'Distribution zone deleted' AS result;
        END IF;
    END IF;
END//
DELIMITER ;

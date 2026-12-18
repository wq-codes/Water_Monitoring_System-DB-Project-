USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_delete_reservoir;
DELIMITER //
CREATE PROCEDURE sp_delete_reservoir(IN p_reservoir_id INT UNSIGNED)
BEGIN
    DECLARE v_reservoir_id INT UNSIGNED DEFAULT NULL;
    DECLARE v_zone_links INT UNSIGNED DEFAULT 0;
    DECLARE v_supply_records INT UNSIGNED DEFAULT 0;
    DECLARE v_dependencies VARCHAR(1000) DEFAULT '';

    SELECT reservoir_id INTO v_reservoir_id
    FROM Reservoir
    WHERE reservoir_id = p_reservoir_id
    FOR UPDATE;

    IF v_reservoir_id IS NULL THEN
        SELECT 'Reservoir not found' AS result;
    ELSE
        SELECT COUNT(*) INTO v_zone_links
        FROM ReservoirZone
        WHERE reservoir_id = p_reservoir_id;
        SELECT COUNT(*) INTO v_supply_records
        FROM ZoneSupply
        WHERE reservoir_id = p_reservoir_id;

        SET v_dependencies = CONCAT_WS(
            ', ',
            IF(v_zone_links > 0, CONCAT(v_zone_links, ' distribution zone connection(s)'), NULL),
            IF(v_supply_records > 0, CONCAT(v_supply_records, ' water supply record(s)'), NULL)
        );

        IF v_dependencies <> '' THEN
            SELECT CONCAT(
                'Cannot delete reservoir: ', v_dependencies,
                ' still depend on it. Remove or reassign those records first.'
            ) AS result;
        ELSE
            DELETE FROM Reservoir WHERE reservoir_id = p_reservoir_id;
            SELECT 'Reservoir deleted' AS result;
        END IF;
    END IF;
END//
DELIMITER ;

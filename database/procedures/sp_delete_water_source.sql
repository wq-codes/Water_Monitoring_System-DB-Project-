USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_delete_water_source;
DELIMITER //
CREATE PROCEDURE sp_delete_water_source(IN p_water_source_id INT UNSIGNED)
BEGIN
    DECLARE v_water_source_id INT UNSIGNED DEFAULT NULL;
    DECLARE v_link_count INT UNSIGNED DEFAULT 0;
    DECLARE v_dependencies VARCHAR(1000) DEFAULT '';

    SELECT water_source_id INTO v_water_source_id
    FROM WaterSource
    WHERE water_source_id = p_water_source_id
    FOR UPDATE;

    IF v_water_source_id IS NULL THEN
        SELECT 'Water source not found' AS result;
    ELSE
        SELECT COUNT(*) INTO v_link_count
        FROM PlantSource
        WHERE water_source_id = p_water_source_id;

        IF v_link_count > 0 THEN
            SET v_dependencies = CONCAT(v_link_count, ' treatment plant connection(s)');
        END IF;

        IF v_dependencies <> '' THEN
            SELECT CONCAT(
                'Cannot delete water source: ', v_dependencies,
                ' still depend on it. Remove or reassign those connections first.'
            ) AS result;
        ELSE
            DELETE FROM WaterSource WHERE water_source_id = p_water_source_id;
            SELECT 'Water source deleted' AS result;
        END IF;
    END IF;
END//
DELIMITER ;

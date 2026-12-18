USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_delete_treatment_plant;
DELIMITER //
CREATE PROCEDURE sp_delete_treatment_plant(IN p_treatment_plant_id INT UNSIGNED)
BEGIN
    DECLARE v_treatment_plant_id INT UNSIGNED DEFAULT NULL;
    DECLARE v_source_links INT UNSIGNED DEFAULT 0;
    DECLARE v_reservoirs INT UNSIGNED DEFAULT 0;
    DECLARE v_dependencies VARCHAR(1000) DEFAULT '';

    SELECT treatment_plant_id INTO v_treatment_plant_id
    FROM TreatmentPlant
    WHERE treatment_plant_id = p_treatment_plant_id
    FOR UPDATE;

    IF v_treatment_plant_id IS NULL THEN
        SELECT 'Treatment plant not found' AS result;
    ELSE
        SELECT COUNT(*) INTO v_source_links
        FROM PlantSource
        WHERE treatment_plant_id = p_treatment_plant_id;
        SELECT COUNT(*) INTO v_reservoirs
        FROM Reservoir
        WHERE treatment_plant_id = p_treatment_plant_id;

        SET v_dependencies = CONCAT_WS(
            ', ',
            IF(v_source_links > 0, CONCAT(v_source_links, ' water source connection(s)'), NULL),
            IF(v_reservoirs > 0, CONCAT(v_reservoirs, ' reservoir(s)'), NULL)
        );

        IF v_dependencies <> '' THEN
            SELECT CONCAT(
                'Cannot delete treatment plant: ', v_dependencies,
                ' still depend on it. Remove or reassign those records first.'
            ) AS result;
        ELSE
            DELETE FROM TreatmentPlant WHERE treatment_plant_id = p_treatment_plant_id;
            SELECT 'Treatment plant deleted' AS result;
        END IF;
    END IF;
END//
DELIMITER ;

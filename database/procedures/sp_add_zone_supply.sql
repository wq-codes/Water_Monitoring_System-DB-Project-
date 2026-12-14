-- Record water supplied to a zone by its assigned Operator.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_zone_supply;
DELIMITER $$
CREATE PROCEDURE sp_add_zone_supply(
    IN p_zone_id INT UNSIGNED,
    IN p_reservoir_id INT UNSIGNED,
    IN p_operator_user_id INT UNSIGNED,
    IN p_period_start DATETIME,
    IN p_period_end DATETIME,
    IN p_volume_supplied DECIMAL(14, 2)
)
BEGIN
    DECLARE v_assignment_count INT DEFAULT 0;

    -- Confirm that this active Operator is assigned to the selected zone.
    SELECT COUNT(*) INTO v_assignment_count
    FROM DistributionZone AS z
    JOIN SystemUser AS u ON u.user_id = z.operator_user_id
    JOIN Role AS r ON r.role_id = u.role_id
    WHERE z.zone_id = p_zone_id
      AND z.operator_user_id = p_operator_user_id
      AND r.role_name = 'Operator'
      AND u.account_status = 'Active';

    IF v_assignment_count = 0 THEN
        SELECT 'Operator is not assigned to this zone' AS result;
    ELSE
        -- The table constraints check the reservoir-zone link and supply values.
        INSERT INTO ZoneSupply (
            reservoir_id, zone_id, recorded_by_user_id,
            period_start, period_end, volume_supplied
        )
        VALUES (
            p_reservoir_id, p_zone_id, p_operator_user_id,
            p_period_start, p_period_end, p_volume_supplied
        );

        SELECT LAST_INSERT_ID() AS zone_supply_id;
    END IF;
END$$
DELIMITER ;

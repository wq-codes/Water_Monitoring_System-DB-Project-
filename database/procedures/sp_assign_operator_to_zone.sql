-- Assign a zone to an active user with the Operator role.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_assign_operator_to_zone;
DELIMITER $$
CREATE PROCEDURE sp_assign_operator_to_zone(
    IN p_zone_id INT UNSIGNED,
    IN p_user_id INT UNSIGNED
)
BEGIN
    DECLARE v_operator_count INT DEFAULT 0;
    DECLARE v_zone_count INT DEFAULT 0;

    -- Confirm that the zone exists.
    SELECT COUNT(*) INTO v_zone_count
    FROM DistributionZone
    WHERE zone_id = p_zone_id;

    -- Confirm that the selected account is an active Operator.
    SELECT COUNT(*) INTO v_operator_count
    FROM SystemUser AS u
    JOIN Role AS r ON r.role_id = u.role_id
    WHERE u.user_id = p_user_id
      AND r.role_name = 'Operator'
      AND u.account_status = 'Active';

    IF v_zone_count = 0 THEN
        SELECT 'Zone not found' AS result;
    ELSEIF v_operator_count = 0 THEN
        SELECT 'Selected user is not an active Operator' AS result;
    ELSE
        UPDATE DistributionZone
        SET operator_user_id = p_user_id
        WHERE zone_id = p_zone_id;

        SELECT 'Operator assigned to zone' AS result;
    END IF;
END$$
DELIMITER ;

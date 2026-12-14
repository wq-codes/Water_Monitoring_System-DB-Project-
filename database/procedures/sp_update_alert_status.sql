-- Change an alert status and set its resolution time when resolved.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_update_alert_status;
DELIMITER $$
CREATE PROCEDURE sp_update_alert_status(
    IN p_alert_id BIGINT UNSIGNED,
    IN p_alert_status VARCHAR(20)
)
BEGIN
    DECLARE v_alert_count INT DEFAULT 0;

    -- Confirm that the alert exists.
    SELECT COUNT(*) INTO v_alert_count
    FROM Alert
    WHERE alert_id = p_alert_id;

    IF v_alert_count = 0 THEN
        SELECT 'Alert not found' AS result;
    ELSEIF TRIM(p_alert_status) NOT IN ('Open', 'In Progress', 'Resolved') THEN
        SELECT 'Choose Open, In Progress, or Resolved' AS result;
    ELSE
        UPDATE Alert
        SET alert_status = TRIM(p_alert_status),
            resolved_at = IF(TRIM(p_alert_status) = 'Resolved', NOW(), NULL)
        WHERE alert_id = p_alert_id;

        SELECT 'Alert status updated' AS result;
    END IF;
END$$
DELIMITER ;

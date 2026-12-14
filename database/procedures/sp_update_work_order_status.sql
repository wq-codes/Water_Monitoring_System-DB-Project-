-- Change a work order status and set its closing time when completed.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_update_work_order_status;
DELIMITER $$
CREATE PROCEDURE sp_update_work_order_status(
    IN p_work_order_id BIGINT UNSIGNED,
    IN p_work_order_status VARCHAR(20)
)
BEGIN
    DECLARE v_work_order_count INT DEFAULT 0;

    -- Confirm that the work order exists.
    SELECT COUNT(*) INTO v_work_order_count
    FROM MaintenanceWorkOrder
    WHERE work_order_id = p_work_order_id;

    IF v_work_order_count = 0 THEN
        SELECT 'Work order not found' AS result;
    ELSEIF TRIM(p_work_order_status) NOT IN ('Open', 'In Progress', 'Completed', 'Cancelled') THEN
        SELECT 'Choose Open, In Progress, Completed, or Cancelled' AS result;
    ELSE
        UPDATE MaintenanceWorkOrder
        SET work_order_status = TRIM(p_work_order_status),
            closed_at = IF(TRIM(p_work_order_status) = 'Completed', NOW(), NULL)
        WHERE work_order_id = p_work_order_id;

        SELECT 'Work order status updated' AS result;
    END IF;
END$$
DELIMITER ;

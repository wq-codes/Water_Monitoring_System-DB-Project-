-- Assign a maintenance work order only to a user with the Technician role.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_assign_technician_to_work_order;
DELIMITER $$
CREATE PROCEDURE sp_assign_technician_to_work_order(
    IN p_work_order_id BIGINT UNSIGNED,
    IN p_user_id INT UNSIGNED
)
BEGIN
    DECLARE v_technician_count INT DEFAULT 0;
    DECLARE v_work_order_count INT DEFAULT 0;

    -- Confirm that the requested work order exists.
    SELECT COUNT(*) INTO v_work_order_count
    FROM MaintenanceWorkOrder
    WHERE work_order_id = p_work_order_id;

    -- Confirm that the selected employee has the Technician role.
    SELECT COUNT(*) INTO v_technician_count
    FROM SystemUser AS u
    JOIN Role AS r ON r.role_id = u.role_id
    WHERE u.user_id = p_user_id
      AND r.role_name = 'Technician'
      AND u.account_status = 'Active';

    IF v_work_order_count = 0 THEN
        SELECT 'Work order not found' AS result;
    ELSEIF v_technician_count = 0 THEN
        SELECT 'Selected user does not have the Technician role' AS result;
    ELSE
        UPDATE MaintenanceWorkOrder
        SET assigned_user_id = p_user_id
        WHERE work_order_id = p_work_order_id;

        SELECT 'Technician assigned' AS result;
    END IF;
END$$
DELIMITER ;

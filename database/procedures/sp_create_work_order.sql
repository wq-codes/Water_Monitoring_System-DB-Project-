-- Create a maintenance work order for an alert.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_create_work_order;
DELIMITER $$
CREATE PROCEDURE sp_create_work_order(
    IN p_alert_id BIGINT UNSIGNED,
    IN p_assigned_user_id INT UNSIGNED,
    IN p_work_order_title VARCHAR(150),
    IN p_work_order_details VARCHAR(1000)
)
BEGIN
    -- The employee can be assigned now or later by an administrator.
    INSERT INTO MaintenanceWorkOrder (alert_id, assigned_user_id, work_order_title, work_order_details)
    VALUES (p_alert_id, p_assigned_user_id, TRIM(p_work_order_title), p_work_order_details);

    SELECT LAST_INSERT_ID() AS work_order_id;
END$$
DELIMITER ;

-- Table definition for MaintenanceWorkOrder.
USE water_monitoring;

-- Store maintenance tasks raised for alerts and assigned to employees.
CREATE TABLE IF NOT EXISTS MaintenanceWorkOrder (
    work_order_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    alert_id BIGINT UNSIGNED NOT NULL,
    assigned_user_id INT UNSIGNED NULL,
    work_order_title VARCHAR(150) NOT NULL,
    work_order_details VARCHAR(1000) NULL,
    work_order_status VARCHAR(20) NOT NULL DEFAULT 'Open',
    opened_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    closed_at DATETIME NULL,
    CONSTRAINT maintenance_work_order_id_is_primary_key PRIMARY KEY (work_order_id),
    CONSTRAINT maintenance_work_order_alert_must_exist FOREIGN KEY (alert_id)
        REFERENCES Alert (alert_id),
    CONSTRAINT maintenance_work_order_assignee_must_exist FOREIGN KEY (assigned_user_id)
        REFERENCES SystemUser (user_id),
    CONSTRAINT maintenance_work_order_status_must_be_valid CHECK (work_order_status IN ('Open', 'In Progress', 'Completed', 'Cancelled')),
    CONSTRAINT maintenance_work_order_close_time_must_match_status CHECK (
        (work_order_status = 'Completed' AND closed_at IS NOT NULL)
        OR (work_order_status <> 'Completed' AND closed_at IS NULL)
    )
) ENGINE = InnoDB;


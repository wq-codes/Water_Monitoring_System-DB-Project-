-- Create an employee account with an approved operational role.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_create_employee;
DELIMITER $$
CREATE PROCEDURE sp_create_employee(
    IN p_username VARCHAR(80),
    IN p_email VARCHAR(254),
    IN p_password_hash VARCHAR(255),
    IN p_role_name VARCHAR(50)
)
BEGIN
    DECLARE v_role_id INT UNSIGNED DEFAULT NULL;
    DECLARE v_role_count INT DEFAULT 0;

    -- Employees may be Operators or Technicians; Admin and Consumer are assigned separately.
    SELECT COUNT(*) INTO v_role_count
    FROM Role
    WHERE role_name = TRIM(p_role_name)
      AND role_name IN ('Operator', 'Technician');

    IF v_role_count = 0 THEN
        SELECT NULL AS user_id, 'Choose Operator or Technician' AS result;
    ELSE
        SELECT role_id INTO v_role_id
        FROM Role
        WHERE role_name = TRIM(p_role_name);

        -- The backend supplies the password hash after an admin approves the employee role.
        INSERT INTO SystemUser (role_id, username, email, password_hash)
        VALUES (
            v_role_id,
            LOWER(TRIM(p_username)),
            LOWER(TRIM(p_email)),
            p_password_hash
        );

        SELECT LAST_INSERT_ID() AS user_id, TRIM(p_role_name) AS assigned_role;
    END IF;
END$$
DELIMITER ;

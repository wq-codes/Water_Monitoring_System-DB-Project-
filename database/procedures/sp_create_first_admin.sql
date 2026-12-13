-- Create the first Administrator account during the private setup flow.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_create_first_admin;
DELIMITER $$
CREATE PROCEDURE sp_create_first_admin(
    IN p_username VARCHAR(80),
    IN p_email VARCHAR(254),
    IN p_password_hash VARCHAR(255)
)
BEGIN
    DECLARE v_admin_role_id INT UNSIGNED;
    DECLARE v_admin_count INT DEFAULT 0;

    -- Find the fixed Administrator role and check if an admin account already exists.
    SELECT role_id INTO v_admin_role_id
    FROM Role
    WHERE role_name = 'Administrator';

    SELECT COUNT(*) INTO v_admin_count
    FROM SystemUser
    WHERE role_id = v_admin_role_id;

    -- Add the first admin only; the backend should close the setup page afterward.
    IF v_admin_count = 0 THEN
        INSERT INTO SystemUser (role_id, username, email, password_hash)
        VALUES (
            v_admin_role_id,
            LOWER(TRIM(p_username)),
            LOWER(TRIM(p_email)),
            p_password_hash
        );

        SELECT LAST_INSERT_ID() AS user_id, 'Administrator created' AS result;
    ELSE
        SELECT NULL AS user_id, 'Administrator already exists' AS result;
    END IF;
END$$
DELIMITER ;

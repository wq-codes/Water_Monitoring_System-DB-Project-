-- Register a consumer account with the fixed Consumer role and create its profile.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_register_consumer;
DELIMITER $$
CREATE PROCEDURE sp_register_consumer(
    IN p_username VARCHAR(80),
    IN p_email VARCHAR(254),
    IN p_password_hash VARCHAR(255),
    IN p_consumer_name VARCHAR(150),
    IN p_phone VARCHAR(40),
    IN p_service_address VARCHAR(255)
)
BEGIN
    DECLARE v_role_id INT UNSIGNED;
    DECLARE v_user_id INT UNSIGNED;

    -- Use the fixed Consumer role so public registration cannot pick an employee role.
    SELECT role_id INTO v_role_id
    FROM Role
    WHERE role_name = 'Consumer';

    -- Add a login account and link the consumer profile to it.
    INSERT INTO SystemUser (role_id, username, email, password_hash)
    VALUES (v_role_id, LOWER(TRIM(p_username)), LOWER(TRIM(p_email)), p_password_hash);

    SET v_user_id = LAST_INSERT_ID();

    INSERT INTO Consumer (user_id, consumer_name, email, phone, service_address)
    VALUES (v_user_id, TRIM(p_consumer_name), LOWER(TRIM(p_email)), p_phone, TRIM(p_service_address));

    SELECT v_user_id AS user_id, LAST_INSERT_ID() AS consumer_id;
END$$
DELIMITER ;

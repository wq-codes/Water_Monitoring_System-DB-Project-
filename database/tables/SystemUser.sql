-- Table definition for SystemUser.
USE water_monitoring;

-- Store login accounts separately from consumer profile details.
CREATE TABLE IF NOT EXISTS SystemUser (
    user_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    role_id INT UNSIGNED NOT NULL,
    username VARCHAR(80) NOT NULL,
    email VARCHAR(254) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    account_status VARCHAR(20) NOT NULL DEFAULT 'Active',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT system_user_id_is_primary_key PRIMARY KEY (user_id),
    CONSTRAINT system_user_username_must_be_unique UNIQUE (username),
    CONSTRAINT system_user_email_must_be_unique UNIQUE (email),
    CONSTRAINT system_user_role_must_exist FOREIGN KEY (role_id)
        REFERENCES Role (role_id),
    CONSTRAINT system_user_status_must_be_valid CHECK (account_status IN ('Active', 'Disabled'))
) ENGINE = InnoDB;


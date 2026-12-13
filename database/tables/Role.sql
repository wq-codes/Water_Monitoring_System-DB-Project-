-- Table definition for Role.
USE water_monitoring;

-- Store the fixed roles that can be assigned to system users.
CREATE TABLE IF NOT EXISTS Role (
    role_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    role_name VARCHAR(50) NOT NULL,
    role_description VARCHAR(255) NULL,
    CONSTRAINT role_id_is_primary_key PRIMARY KEY (role_id),
    CONSTRAINT role_name_must_be_unique UNIQUE (role_name)
) ENGINE = InnoDB;


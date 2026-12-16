USE water_monitoring;

CREATE TABLE IF NOT EXISTS Role (
    role_id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    role_name VARCHAR(50) NOT NULL,
    role_description VARCHAR(255) NULL,
    CONSTRAINT role_name_must_be_unique UNIQUE (role_name)
);

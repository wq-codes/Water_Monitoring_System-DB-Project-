-- Table definition for Consumer.
USE water_monitoring;

-- Store consumer profile information. A profile may exist without a login.
CREATE TABLE IF NOT EXISTS Consumer (
    consumer_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id INT UNSIGNED NULL,
    consumer_name VARCHAR(150) NOT NULL,
    email VARCHAR(254) NULL,
    phone VARCHAR(40) NULL,
    service_address VARCHAR(255) NOT NULL,
    CONSTRAINT consumer_id_is_primary_key PRIMARY KEY (consumer_id),
    CONSTRAINT consumer_login_must_be_unique UNIQUE (user_id),
    CONSTRAINT consumer_email_must_be_unique UNIQUE (email),
    CONSTRAINT consumer_user_must_exist FOREIGN KEY (user_id)
        REFERENCES SystemUser (user_id)
        ON DELETE SET NULL
) ENGINE = InnoDB;


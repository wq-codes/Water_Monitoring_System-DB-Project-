-- Table definition for DistributionZone.
USE water_monitoring;

-- Store the distribution zones served by the system.
CREATE TABLE IF NOT EXISTS DistributionZone (
    zone_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    operator_user_id INT UNSIGNED NULL,
    zone_name VARCHAR(100) NOT NULL,
    zone_type VARCHAR(50) NOT NULL,
    location_description VARCHAR(255) NULL,
    CONSTRAINT distribution_zone_id_is_primary_key PRIMARY KEY (zone_id),
    CONSTRAINT distribution_zone_name_must_be_unique UNIQUE (zone_name),
    CONSTRAINT distribution_zone_operator_must_exist FOREIGN KEY (operator_user_id)
        REFERENCES SystemUser (user_id)
) ENGINE = InnoDB;


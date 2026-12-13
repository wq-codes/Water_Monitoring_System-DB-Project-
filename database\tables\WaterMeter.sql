-- Table definition for WaterMeter.
USE water_monitoring;

-- Store meters assigned to consumers.
CREATE TABLE IF NOT EXISTS WaterMeter (
    water_meter_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    consumer_id INT UNSIGNED NOT NULL,
    meter_number VARCHAR(100) NOT NULL,
    installed_on DATE NULL,
    meter_status VARCHAR(20) NOT NULL DEFAULT 'Active',
    CONSTRAINT water_meter_id_is_primary_key PRIMARY KEY (water_meter_id),
    CONSTRAINT water_meter_number_must_be_unique UNIQUE (meter_number),
    CONSTRAINT water_meter_consumer_must_exist FOREIGN KEY (consumer_id)
        REFERENCES Consumer (consumer_id),
    CONSTRAINT water_meter_status_must_be_valid CHECK (meter_status IN ('Active', 'Inactive', 'Needs Repair'))
) ENGINE = InnoDB;


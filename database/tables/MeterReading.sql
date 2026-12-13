-- Table definition for MeterReading.
USE water_monitoring;

-- Store meter readings over time for each consumer meter.
CREATE TABLE IF NOT EXISTS MeterReading (
    meter_reading_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    water_meter_id INT UNSIGNED NOT NULL,
    reading_value DECIMAL(14, 3) NOT NULL,
    recorded_at DATETIME NOT NULL,
    CONSTRAINT meter_reading_id_is_primary_key PRIMARY KEY (meter_reading_id),
    CONSTRAINT meter_reading_time_must_be_unique UNIQUE (water_meter_id, recorded_at),
    CONSTRAINT meter_reading_meter_must_exist FOREIGN KEY (water_meter_id)
        REFERENCES WaterMeter (water_meter_id),
    CONSTRAINT meter_reading_value_must_not_be_negative CHECK (reading_value >= 0)
) ENGINE = InnoDB;


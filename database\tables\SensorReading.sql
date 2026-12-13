-- Table definition for SensorReading.
USE water_monitoring;

-- Store timestamped sensor readings.
CREATE TABLE IF NOT EXISTS SensorReading (
    sensor_reading_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    sensor_id INT UNSIGNED NOT NULL,
    reading_value DECIMAL(14, 4) NOT NULL,
    recorded_at DATETIME NOT NULL,
    CONSTRAINT sensor_reading_id_is_primary_key PRIMARY KEY (sensor_reading_id),
    CONSTRAINT sensor_reading_sensor_must_exist FOREIGN KEY (sensor_id)
        REFERENCES Sensor (sensor_id)
) ENGINE = InnoDB;


-- Table definition for Sensor.
USE water_monitoring;

-- Store sensors, the station they are at, and what they measure.
CREATE TABLE IF NOT EXISTS Sensor (
    sensor_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    station_id INT UNSIGNED NOT NULL,
    measurement_type_id INT UNSIGNED NOT NULL,
    serial_number VARCHAR(100) NOT NULL,
    installed_on DATE NULL,
    sensor_status VARCHAR(20) NOT NULL DEFAULT 'Active',
    CONSTRAINT sensor_id_is_primary_key PRIMARY KEY (sensor_id),
    CONSTRAINT sensor_serial_number_must_be_unique UNIQUE (serial_number),
    CONSTRAINT sensor_station_must_exist FOREIGN KEY (station_id)
        REFERENCES MonitoringStation (station_id),
    CONSTRAINT sensor_measurement_type_must_exist FOREIGN KEY (measurement_type_id)
        REFERENCES MeasurementType (measurement_type_id),
    CONSTRAINT sensor_status_must_be_valid CHECK (sensor_status IN ('Active', 'Inactive', 'Needs Repair'))
) ENGINE = InnoDB;


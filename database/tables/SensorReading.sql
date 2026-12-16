USE water_monitoring;

CREATE TABLE IF NOT EXISTS SensorReading (
    sensor_reading_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    sensor_id INT UNSIGNED NOT NULL,
    reading_value DECIMAL(14, 4) NOT NULL,
    recorded_at DATETIME NOT NULL,
    CONSTRAINT sensor_reading_sensor_must_exist FOREIGN KEY (sensor_id)
        REFERENCES Sensor (sensor_id)
);

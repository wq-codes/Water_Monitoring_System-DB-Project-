-- Table definition for Alert.
USE water_monitoring;

-- Store alerts raised from one sensor reading or one sample result.
CREATE TABLE IF NOT EXISTS Alert (
    alert_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    station_id INT UNSIGNED NOT NULL,
    sensor_reading_id BIGINT UNSIGNED NULL,
    sample_result_id BIGINT UNSIGNED NULL,
    severity VARCHAR(20) NOT NULL,
    alert_message VARCHAR(500) NOT NULL,
    alert_status VARCHAR(20) NOT NULL DEFAULT 'Open',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_at DATETIME NULL,
    CONSTRAINT alert_id_is_primary_key PRIMARY KEY (alert_id),
    CONSTRAINT alert_station_must_exist FOREIGN KEY (station_id)
        REFERENCES MonitoringStation (station_id),
    CONSTRAINT alert_sensor_reading_must_exist FOREIGN KEY (sensor_reading_id)
        REFERENCES SensorReading (sensor_reading_id),
    CONSTRAINT alert_sample_result_must_exist FOREIGN KEY (sample_result_id)
        REFERENCES SampleResult (sample_result_id),
    CONSTRAINT alert_severity_must_be_valid CHECK (severity IN ('Low', 'Medium', 'High', 'Critical')),
    CONSTRAINT alert_status_must_be_valid CHECK (alert_status IN ('Open', 'In Progress', 'Resolved')),
    CONSTRAINT alert_must_have_one_source CHECK (
        (sensor_reading_id IS NOT NULL AND sample_result_id IS NULL)
        OR (sensor_reading_id IS NULL AND sample_result_id IS NOT NULL)
    ),
    CONSTRAINT alert_resolution_time_must_match_status CHECK (
        (alert_status = 'Resolved' AND resolved_at IS NOT NULL)
        OR (alert_status <> 'Resolved' AND resolved_at IS NULL)
    )
) ENGINE = InnoDB;


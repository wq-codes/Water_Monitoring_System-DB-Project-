-- Table definition for WaterSample.
USE water_monitoring;

-- Store water samples collected at monitoring stations.
CREATE TABLE IF NOT EXISTS WaterSample (
    water_sample_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    station_id INT UNSIGNED NOT NULL,
    collected_by_user_id INT UNSIGNED NULL,
    sample_code VARCHAR(80) NOT NULL,
    collected_at DATETIME NOT NULL,
    CONSTRAINT water_sample_id_is_primary_key PRIMARY KEY (water_sample_id),
    CONSTRAINT water_sample_code_must_be_unique UNIQUE (sample_code),
    CONSTRAINT water_sample_station_must_exist FOREIGN KEY (station_id)
        REFERENCES MonitoringStation (station_id),
    CONSTRAINT water_sample_collector_must_exist FOREIGN KEY (collected_by_user_id)
        REFERENCES SystemUser (user_id)
) ENGINE = InnoDB;


-- Table definition for MonitoringStation.
USE water_monitoring;

-- Store monitoring stations and their optional distribution zone.
CREATE TABLE IF NOT EXISTS MonitoringStation (
    station_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    zone_id INT UNSIGNED NULL,
    station_name VARCHAR(120) NOT NULL,
    location_description VARCHAR(255) NULL,
    CONSTRAINT monitoring_station_id_is_primary_key PRIMARY KEY (station_id),
    CONSTRAINT monitoring_station_name_must_be_unique UNIQUE (station_name),
    CONSTRAINT monitoring_station_zone_must_exist FOREIGN KEY (zone_id)
        REFERENCES DistributionZone (zone_id)
) ENGINE = InnoDB;


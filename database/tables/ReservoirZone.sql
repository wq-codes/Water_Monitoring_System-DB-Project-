-- Table definition for ReservoirZone.
USE water_monitoring;

-- Connect reservoirs to the zones they supply.
CREATE TABLE IF NOT EXISTS ReservoirZone (
    reservoir_id INT UNSIGNED NOT NULL,
    zone_id INT UNSIGNED NOT NULL,
    CONSTRAINT reservoir_zone_pair_is_primary_key PRIMARY KEY (reservoir_id, zone_id),
    CONSTRAINT reservoir_zone_reservoir_must_exist FOREIGN KEY (reservoir_id)
        REFERENCES Reservoir (reservoir_id),
    CONSTRAINT reservoir_zone_zone_must_exist FOREIGN KEY (zone_id)
        REFERENCES DistributionZone (zone_id)
) ENGINE = InnoDB;


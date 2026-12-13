-- Table definition for ZoneSupply.
USE water_monitoring;

-- Record the amount supplied from a reservoir to a zone during a period.
CREATE TABLE IF NOT EXISTS ZoneSupply (
    zone_supply_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    reservoir_id INT UNSIGNED NOT NULL,
    zone_id INT UNSIGNED NOT NULL,
    period_start DATETIME NOT NULL,
    period_end DATETIME NOT NULL,
    volume_supplied DECIMAL(14, 2) NOT NULL,
    CONSTRAINT zone_supply_id_is_primary_key PRIMARY KEY (zone_supply_id),
    CONSTRAINT zone_supply_reservoir_must_exist FOREIGN KEY (reservoir_id)
        REFERENCES Reservoir (reservoir_id),
    CONSTRAINT zone_supply_zone_must_exist FOREIGN KEY (zone_id)
        REFERENCES DistributionZone (zone_id),
    CONSTRAINT zone_supply_volume_must_not_be_negative CHECK (volume_supplied >= 0),
    CONSTRAINT zone_supply_period_must_be_valid CHECK (period_end >= period_start)
) ENGINE = InnoDB;


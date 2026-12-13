-- Table definition for PipeSegment.
USE water_monitoring;

-- Store pipelines and the zone they belong to.
CREATE TABLE IF NOT EXISTS PipeSegment (
    pipe_segment_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    zone_id INT UNSIGNED NOT NULL,
    pipe_code VARCHAR(60) NOT NULL,
    material VARCHAR(60) NOT NULL,
    length_m DECIMAL(10, 2) NULL,
    installed_on DATE NULL,
    CONSTRAINT pipe_segment_id_is_primary_key PRIMARY KEY (pipe_segment_id),
    CONSTRAINT pipe_segment_code_must_be_unique UNIQUE (pipe_code),
    CONSTRAINT pipe_segment_zone_must_exist FOREIGN KEY (zone_id)
        REFERENCES DistributionZone (zone_id),
    CONSTRAINT pipe_segment_length_must_be_positive CHECK (length_m IS NULL OR length_m > 0)
) ENGINE = InnoDB;


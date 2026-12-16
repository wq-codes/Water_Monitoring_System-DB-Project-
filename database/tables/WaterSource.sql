USE water_monitoring;

CREATE TABLE IF NOT EXISTS WaterSource (
    water_source_id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    source_name VARCHAR(120) NOT NULL,
    source_type VARCHAR(50) NOT NULL,
    location_description VARCHAR(255) NULL,
    CONSTRAINT water_source_name_must_be_unique UNIQUE (source_name)
);

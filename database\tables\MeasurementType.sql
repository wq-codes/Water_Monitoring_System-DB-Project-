-- Table definition for MeasurementType.
USE water_monitoring;

-- Store the types of measurements and their standard units.
CREATE TABLE IF NOT EXISTS MeasurementType (
    measurement_type_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    measurement_name VARCHAR(100) NOT NULL,
    unit_name VARCHAR(40) NOT NULL,
    CONSTRAINT measurement_type_id_is_primary_key PRIMARY KEY (measurement_type_id),
    CONSTRAINT measurement_name_and_unit_must_be_unique UNIQUE (measurement_name, unit_name)
) ENGINE = InnoDB;


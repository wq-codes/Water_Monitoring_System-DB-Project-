USE water_monitoring;

CREATE TABLE IF NOT EXISTS MeasurementType (
    measurement_type_id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    measurement_name VARCHAR(100) NOT NULL,
    unit_name VARCHAR(40) NOT NULL,
    CONSTRAINT measurement_name_and_unit_must_be_unique UNIQUE (measurement_name, unit_name)
);

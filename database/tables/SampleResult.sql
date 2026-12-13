-- Table definition for SampleResult.
USE water_monitoring;

-- Store the individual test results for each water sample.
CREATE TABLE IF NOT EXISTS SampleResult (
    sample_result_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    water_sample_id BIGINT UNSIGNED NOT NULL,
    measurement_type_id INT UNSIGNED NOT NULL,
    result_value DECIMAL(14, 4) NOT NULL,
    tested_at DATETIME NOT NULL,
    CONSTRAINT sample_result_id_is_primary_key PRIMARY KEY (sample_result_id),
    CONSTRAINT sample_result_test_must_be_unique UNIQUE (water_sample_id, measurement_type_id),
    CONSTRAINT sample_result_sample_must_exist FOREIGN KEY (water_sample_id)
        REFERENCES WaterSample (water_sample_id),
    CONSTRAINT sample_result_measurement_type_must_exist FOREIGN KEY (measurement_type_id)
        REFERENCES MeasurementType (measurement_type_id)
) ENGINE = InnoDB;


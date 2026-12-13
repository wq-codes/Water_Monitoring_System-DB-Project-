-- Table definition for TreatmentPlant.
USE water_monitoring;

-- Store treatment plant details.
CREATE TABLE IF NOT EXISTS TreatmentPlant (
    treatment_plant_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    plant_name VARCHAR(120) NOT NULL,
    location_description VARCHAR(255) NULL,
    CONSTRAINT treatment_plant_id_is_primary_key PRIMARY KEY (treatment_plant_id),
    CONSTRAINT treatment_plant_name_must_be_unique UNIQUE (plant_name)
) ENGINE = InnoDB;


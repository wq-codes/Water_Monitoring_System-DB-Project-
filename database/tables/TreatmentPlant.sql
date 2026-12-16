USE water_monitoring;

CREATE TABLE IF NOT EXISTS TreatmentPlant (
    treatment_plant_id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    plant_name VARCHAR(120) NOT NULL,
    location_description VARCHAR(255) NULL,
    CONSTRAINT treatment_plant_name_must_be_unique UNIQUE (plant_name)
);

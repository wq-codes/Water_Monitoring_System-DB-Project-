-- Table definition for PlantSource.
USE water_monitoring;

-- Connect water sources to the plants that receive water from them.
CREATE TABLE IF NOT EXISTS PlantSource (
    water_source_id INT UNSIGNED NOT NULL,
    treatment_plant_id INT UNSIGNED NOT NULL,
    connected_on DATE NULL,
    CONSTRAINT plant_source_pair_is_primary_key PRIMARY KEY (water_source_id, treatment_plant_id),
    CONSTRAINT plant_source_source_must_exist FOREIGN KEY (water_source_id)
        REFERENCES WaterSource (water_source_id),
    CONSTRAINT plant_source_plant_must_exist FOREIGN KEY (treatment_plant_id)
        REFERENCES TreatmentPlant (treatment_plant_id)
) ENGINE = InnoDB;


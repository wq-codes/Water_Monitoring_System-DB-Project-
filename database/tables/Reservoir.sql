-- Table definition for Reservoir.
USE water_monitoring;

-- Store reservoirs and their capacities.
CREATE TABLE IF NOT EXISTS Reservoir (
    reservoir_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    treatment_plant_id INT UNSIGNED NOT NULL,
    reservoir_name VARCHAR(120) NOT NULL,
    capacity_volume DECIMAL(14, 2) NOT NULL,
    CONSTRAINT reservoir_id_is_primary_key PRIMARY KEY (reservoir_id),
    CONSTRAINT reservoir_name_must_be_unique UNIQUE (reservoir_name),
    CONSTRAINT reservoir_plant_must_exist FOREIGN KEY (treatment_plant_id)
        REFERENCES TreatmentPlant (treatment_plant_id),
    CONSTRAINT reservoir_capacity_must_not_be_negative CHECK (capacity_volume >= 0)
) ENGINE = InnoDB;


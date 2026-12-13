-- Select the project database before creating its tables.
USE water_monitoring;

-- Store the fixed roles that can be assigned to system users.
CREATE TABLE IF NOT EXISTS Role (
    role_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    role_name VARCHAR(50) NOT NULL,
    role_description VARCHAR(255) NULL,
    CONSTRAINT role_id_is_primary_key PRIMARY KEY (role_id),
    CONSTRAINT role_name_must_be_unique UNIQUE (role_name)
) ENGINE = InnoDB;

-- Store login accounts separately from consumer profile details.
CREATE TABLE IF NOT EXISTS SystemUser (
    user_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    role_id INT UNSIGNED NOT NULL,
    username VARCHAR(80) NOT NULL,
    email VARCHAR(254) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    account_status VARCHAR(20) NOT NULL DEFAULT 'Active',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT system_user_id_is_primary_key PRIMARY KEY (user_id),
    CONSTRAINT system_user_username_must_be_unique UNIQUE (username),
    CONSTRAINT system_user_email_must_be_unique UNIQUE (email),
    CONSTRAINT system_user_role_must_exist FOREIGN KEY (role_id)
        REFERENCES Role (role_id),
    CONSTRAINT system_user_status_must_be_valid CHECK (account_status IN ('Active', 'Disabled'))
) ENGINE = InnoDB;

-- Store water sources such as rivers, wells, and lakes.
CREATE TABLE IF NOT EXISTS WaterSource (
    water_source_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    source_name VARCHAR(120) NOT NULL,
    source_type VARCHAR(50) NOT NULL,
    location_description VARCHAR(255) NULL,
    CONSTRAINT water_source_id_is_primary_key PRIMARY KEY (water_source_id),
    CONSTRAINT water_source_name_must_be_unique UNIQUE (source_name)
) ENGINE = InnoDB;

-- Store treatment plant details.
CREATE TABLE IF NOT EXISTS TreatmentPlant (
    treatment_plant_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    plant_name VARCHAR(120) NOT NULL,
    location_description VARCHAR(255) NULL,
    CONSTRAINT treatment_plant_id_is_primary_key PRIMARY KEY (treatment_plant_id),
    CONSTRAINT treatment_plant_name_must_be_unique UNIQUE (plant_name)
) ENGINE = InnoDB;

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

-- Store the distribution zones served by the system.
CREATE TABLE IF NOT EXISTS DistributionZone (
    zone_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    zone_name VARCHAR(100) NOT NULL,
    zone_type VARCHAR(50) NOT NULL,
    location_description VARCHAR(255) NULL,
    CONSTRAINT distribution_zone_id_is_primary_key PRIMARY KEY (zone_id),
    CONSTRAINT distribution_zone_name_must_be_unique UNIQUE (zone_name)
) ENGINE = InnoDB;

-- Connect reservoirs to the zones they supply.
CREATE TABLE IF NOT EXISTS ReservoirZone (
    reservoir_id INT UNSIGNED NOT NULL,
    zone_id INT UNSIGNED NOT NULL,
    CONSTRAINT reservoir_zone_pair_is_primary_key PRIMARY KEY (reservoir_id, zone_id),
    CONSTRAINT reservoir_zone_reservoir_must_exist FOREIGN KEY (reservoir_id)
        REFERENCES Reservoir (reservoir_id),
    CONSTRAINT reservoir_zone_zone_must_exist FOREIGN KEY (zone_id)
        REFERENCES DistributionZone (zone_id)
) ENGINE = InnoDB;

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

-- Store monitoring stations and their optional distribution zone.
CREATE TABLE IF NOT EXISTS MonitoringStation (
    station_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    zone_id INT UNSIGNED NULL,
    station_name VARCHAR(120) NOT NULL,
    location_description VARCHAR(255) NULL,
    CONSTRAINT monitoring_station_id_is_primary_key PRIMARY KEY (station_id),
    CONSTRAINT monitoring_station_name_must_be_unique UNIQUE (station_name),
    CONSTRAINT monitoring_station_zone_must_exist FOREIGN KEY (zone_id)
        REFERENCES DistributionZone (zone_id)
) ENGINE = InnoDB;

-- Store the types of measurements and their standard units.
CREATE TABLE IF NOT EXISTS MeasurementType (
    measurement_type_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    measurement_name VARCHAR(100) NOT NULL,
    unit_name VARCHAR(40) NOT NULL,
    CONSTRAINT measurement_type_id_is_primary_key PRIMARY KEY (measurement_type_id),
    CONSTRAINT measurement_name_and_unit_must_be_unique UNIQUE (measurement_name, unit_name)
) ENGINE = InnoDB;

-- Store sensors, the station they are at, and what they measure.
CREATE TABLE IF NOT EXISTS Sensor (
    sensor_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    station_id INT UNSIGNED NOT NULL,
    measurement_type_id INT UNSIGNED NOT NULL,
    serial_number VARCHAR(100) NOT NULL,
    installed_on DATE NULL,
    sensor_status VARCHAR(20) NOT NULL DEFAULT 'Active',
    CONSTRAINT sensor_id_is_primary_key PRIMARY KEY (sensor_id),
    CONSTRAINT sensor_serial_number_must_be_unique UNIQUE (serial_number),
    CONSTRAINT sensor_station_must_exist FOREIGN KEY (station_id)
        REFERENCES MonitoringStation (station_id),
    CONSTRAINT sensor_measurement_type_must_exist FOREIGN KEY (measurement_type_id)
        REFERENCES MeasurementType (measurement_type_id),
    CONSTRAINT sensor_status_must_be_valid CHECK (sensor_status IN ('Active', 'Inactive', 'Needs Repair'))
) ENGINE = InnoDB;

-- Store timestamped sensor readings.
CREATE TABLE IF NOT EXISTS SensorReading (
    sensor_reading_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    sensor_id INT UNSIGNED NOT NULL,
    reading_value DECIMAL(14, 4) NOT NULL,
    recorded_at DATETIME NOT NULL,
    CONSTRAINT sensor_reading_id_is_primary_key PRIMARY KEY (sensor_reading_id),
    CONSTRAINT sensor_reading_sensor_must_exist FOREIGN KEY (sensor_id)
        REFERENCES Sensor (sensor_id)
) ENGINE = InnoDB;

-- Store water samples collected at monitoring stations.
CREATE TABLE IF NOT EXISTS WaterSample (
    water_sample_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    station_id INT UNSIGNED NOT NULL,
    collected_by_user_id INT UNSIGNED NULL,
    sample_code VARCHAR(80) NOT NULL,
    collected_at DATETIME NOT NULL,
    CONSTRAINT water_sample_id_is_primary_key PRIMARY KEY (water_sample_id),
    CONSTRAINT water_sample_code_must_be_unique UNIQUE (sample_code),
    CONSTRAINT water_sample_station_must_exist FOREIGN KEY (station_id)
        REFERENCES MonitoringStation (station_id),
    CONSTRAINT water_sample_collector_must_exist FOREIGN KEY (collected_by_user_id)
        REFERENCES SystemUser (user_id)
) ENGINE = InnoDB;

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

-- Store alerts raised from one sensor reading or one sample result.
CREATE TABLE IF NOT EXISTS Alert (
    alert_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    station_id INT UNSIGNED NOT NULL,
    sensor_reading_id BIGINT UNSIGNED NULL,
    sample_result_id BIGINT UNSIGNED NULL,
    severity VARCHAR(20) NOT NULL,
    alert_message VARCHAR(500) NOT NULL,
    alert_status VARCHAR(20) NOT NULL DEFAULT 'Open',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_at DATETIME NULL,
    CONSTRAINT alert_id_is_primary_key PRIMARY KEY (alert_id),
    CONSTRAINT alert_station_must_exist FOREIGN KEY (station_id)
        REFERENCES MonitoringStation (station_id),
    CONSTRAINT alert_sensor_reading_must_exist FOREIGN KEY (sensor_reading_id)
        REFERENCES SensorReading (sensor_reading_id),
    CONSTRAINT alert_sample_result_must_exist FOREIGN KEY (sample_result_id)
        REFERENCES SampleResult (sample_result_id),
    CONSTRAINT alert_severity_must_be_valid CHECK (severity IN ('Low', 'Medium', 'High', 'Critical')),
    CONSTRAINT alert_status_must_be_valid CHECK (alert_status IN ('Open', 'In Progress', 'Resolved')),
    CONSTRAINT alert_must_have_one_source CHECK (
        (sensor_reading_id IS NOT NULL AND sample_result_id IS NULL)
        OR (sensor_reading_id IS NULL AND sample_result_id IS NOT NULL)
    ),
    CONSTRAINT alert_resolution_time_must_match_status CHECK (
        (alert_status = 'Resolved' AND resolved_at IS NOT NULL)
        OR (alert_status <> 'Resolved' AND resolved_at IS NULL)
    )
) ENGINE = InnoDB;

-- Store maintenance tasks raised for alerts and assigned to employees.
CREATE TABLE IF NOT EXISTS MaintenanceWorkOrder (
    work_order_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    alert_id BIGINT UNSIGNED NOT NULL,
    assigned_user_id INT UNSIGNED NULL,
    work_order_title VARCHAR(150) NOT NULL,
    work_order_details VARCHAR(1000) NULL,
    work_order_status VARCHAR(20) NOT NULL DEFAULT 'Open',
    opened_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    closed_at DATETIME NULL,
    CONSTRAINT maintenance_work_order_id_is_primary_key PRIMARY KEY (work_order_id),
    CONSTRAINT maintenance_work_order_alert_must_exist FOREIGN KEY (alert_id)
        REFERENCES Alert (alert_id),
    CONSTRAINT maintenance_work_order_assignee_must_exist FOREIGN KEY (assigned_user_id)
        REFERENCES SystemUser (user_id),
    CONSTRAINT maintenance_work_order_status_must_be_valid CHECK (work_order_status IN ('Open', 'In Progress', 'Completed', 'Cancelled')),
    CONSTRAINT maintenance_work_order_close_time_must_match_status CHECK (
        (work_order_status = 'Completed' AND closed_at IS NOT NULL)
        OR (work_order_status <> 'Completed' AND closed_at IS NULL)
    )
) ENGINE = InnoDB;

-- Store consumer profile information. A profile may exist without a login.
CREATE TABLE IF NOT EXISTS Consumer (
    consumer_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    user_id INT UNSIGNED NULL,
    consumer_name VARCHAR(150) NOT NULL,
    email VARCHAR(254) NULL,
    phone VARCHAR(40) NULL,
    service_address VARCHAR(255) NOT NULL,
    CONSTRAINT consumer_id_is_primary_key PRIMARY KEY (consumer_id),
    CONSTRAINT consumer_login_must_be_unique UNIQUE (user_id),
    CONSTRAINT consumer_email_must_be_unique UNIQUE (email),
    CONSTRAINT consumer_user_must_exist FOREIGN KEY (user_id)
        REFERENCES SystemUser (user_id)
        ON DELETE SET NULL
) ENGINE = InnoDB;

-- Store meters assigned to consumers.
CREATE TABLE IF NOT EXISTS WaterMeter (
    water_meter_id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    consumer_id INT UNSIGNED NOT NULL,
    meter_number VARCHAR(100) NOT NULL,
    installed_on DATE NULL,
    meter_status VARCHAR(20) NOT NULL DEFAULT 'Active',
    CONSTRAINT water_meter_id_is_primary_key PRIMARY KEY (water_meter_id),
    CONSTRAINT water_meter_number_must_be_unique UNIQUE (meter_number),
    CONSTRAINT water_meter_consumer_must_exist FOREIGN KEY (consumer_id)
        REFERENCES Consumer (consumer_id),
    CONSTRAINT water_meter_status_must_be_valid CHECK (meter_status IN ('Active', 'Inactive', 'Needs Repair'))
) ENGINE = InnoDB;

-- Store meter readings over time for each consumer meter.
CREATE TABLE IF NOT EXISTS MeterReading (
    meter_reading_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    water_meter_id INT UNSIGNED NOT NULL,
    reading_value DECIMAL(14, 3) NOT NULL,
    recorded_at DATETIME NOT NULL,
    CONSTRAINT meter_reading_id_is_primary_key PRIMARY KEY (meter_reading_id),
    CONSTRAINT meter_reading_time_must_be_unique UNIQUE (water_meter_id, recorded_at),
    CONSTRAINT meter_reading_meter_must_exist FOREIGN KEY (water_meter_id)
        REFERENCES WaterMeter (water_meter_id),
    CONSTRAINT meter_reading_value_must_not_be_negative CHECK (reading_value >= 0)
) ENGINE = InnoDB;

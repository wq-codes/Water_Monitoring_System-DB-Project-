USE water_monitoring;

START TRANSACTION;

SELECT u.role_id, u.username, u.email, u.password_hash, u.account_status, u.created_at
INTO @admin_role_id, @admin_username, @admin_email, @admin_password_hash, @admin_status, @admin_created_at
FROM SystemUser u
JOIN Role r ON r.role_id = u.role_id
WHERE r.role_name = 'Administrator'
ORDER BY u.user_id
LIMIT 1;

SELECT role_id, username, email, password_hash, account_status, created_at
INTO @operator_role_id, @operator_username, @operator_email, @operator_password_hash, @operator_status, @operator_created_at
FROM SystemUser
WHERE username = 'demo_operator';

SELECT role_id, username, email, password_hash, account_status, created_at
INTO @consumer_role_id, @consumer_username, @consumer_email, @consumer_password_hash, @consumer_status, @consumer_created_at
FROM SystemUser
WHERE username = 'demo_consumer1';

DELETE FROM WaterBill;
DELETE FROM MeterReading;
DELETE FROM WaterMeter;
DELETE FROM Consumer;
DELETE FROM MaintenanceWorkOrder;
DELETE FROM Alert;
DELETE FROM SampleResult;
DELETE FROM WaterSample;
DELETE FROM SensorReading;
DELETE FROM Sensor;
DELETE FROM MeasurementType;
DELETE FROM ZoneSupply;
DELETE FROM MonitoringStation;
DELETE FROM PipeSegment;
DELETE FROM ReservoirZone;
DELETE FROM DistributionZone;
DELETE FROM Reservoir;
DELETE FROM PlantSource;
DELETE FROM TreatmentPlant;
DELETE FROM WaterSource;
DELETE FROM WaterTariff;

DELETE FROM SystemUser;

ALTER TABLE SystemUser AUTO_INCREMENT = 1;
ALTER TABLE WaterSource AUTO_INCREMENT = 1;
ALTER TABLE TreatmentPlant AUTO_INCREMENT = 1;
ALTER TABLE Reservoir AUTO_INCREMENT = 1;
ALTER TABLE DistributionZone AUTO_INCREMENT = 1;
ALTER TABLE ZoneSupply AUTO_INCREMENT = 1;
ALTER TABLE PipeSegment AUTO_INCREMENT = 1;
ALTER TABLE MonitoringStation AUTO_INCREMENT = 1;
ALTER TABLE MeasurementType AUTO_INCREMENT = 1;
ALTER TABLE Sensor AUTO_INCREMENT = 1;
ALTER TABLE SensorReading AUTO_INCREMENT = 1;
ALTER TABLE WaterSample AUTO_INCREMENT = 1;
ALTER TABLE SampleResult AUTO_INCREMENT = 1;
ALTER TABLE Alert AUTO_INCREMENT = 1;
ALTER TABLE MaintenanceWorkOrder AUTO_INCREMENT = 1;
ALTER TABLE Consumer AUTO_INCREMENT = 1;
ALTER TABLE WaterMeter AUTO_INCREMENT = 1;
ALTER TABLE MeterReading AUTO_INCREMENT = 1;
ALTER TABLE WaterBill AUTO_INCREMENT = 1;

INSERT INTO SystemUser (role_id, username, email, password_hash, account_status, created_at)
VALUES (@admin_role_id, @admin_username, @admin_email, @admin_password_hash, @admin_status, @admin_created_at);
SET @demo_admin_id = LAST_INSERT_ID();
INSERT INTO SystemUser (role_id, username, email, password_hash, account_status, created_at)
VALUES (@operator_role_id, @operator_username, @operator_email, @operator_password_hash, @operator_status, @operator_created_at);
SET @demo_operator_id = LAST_INSERT_ID();
INSERT INTO SystemUser (role_id, username, email, password_hash, account_status, created_at)
VALUES (@consumer_role_id, @consumer_username, @consumer_email, @consumer_password_hash, @consumer_status, @consumer_created_at);
SET @demo_consumer_user_id = LAST_INSERT_ID();

INSERT INTO WaterSource (source_name, source_type, location_description)
VALUES ('North River Intake', 'River', 'North riverbank');
SET @north_source_id = LAST_INSERT_ID();
INSERT INTO WaterSource (source_name, source_type, location_description)
VALUES ('South Borefield', 'Groundwater', 'South service area');
SET @south_source_id = LAST_INSERT_ID();

INSERT INTO TreatmentPlant (plant_name, location_description)
VALUES ('Central Treatment Plant', 'Industrial Road');
SET @central_plant_id = LAST_INSERT_ID();
INSERT INTO TreatmentPlant (plant_name, location_description)
VALUES ('South Treatment Plant', 'Borefield Road');
SET @south_plant_id = LAST_INSERT_ID();

INSERT INTO PlantSource (water_source_id, treatment_plant_id, connected_on) VALUES
    (@north_source_id, @central_plant_id, '2026-01-10'),
    (@south_source_id, @south_plant_id, '2026-03-12');

INSERT INTO Reservoir (treatment_plant_id, reservoir_name, capacity_volume)
VALUES (@central_plant_id, 'North Reservoir', 25000.00);
SET @north_reservoir_id = LAST_INSERT_ID();
INSERT INTO Reservoir (treatment_plant_id, reservoir_name, capacity_volume)
VALUES (@south_plant_id, 'South Reservoir', 18500.00);
SET @south_reservoir_id = LAST_INSERT_ID();

INSERT INTO DistributionZone (operator_user_id, zone_name, zone_type, location_description)
VALUES (@demo_operator_id, 'North District', 'Residential', 'Northern service area');
SET @north_zone_id = LAST_INSERT_ID();
INSERT INTO DistributionZone (operator_user_id, zone_name, zone_type, location_description)
VALUES (@demo_operator_id, 'South District', 'Commercial', 'Southern service area');
SET @south_zone_id = LAST_INSERT_ID();

INSERT INTO ReservoirZone (reservoir_id, zone_id) VALUES
    (@north_reservoir_id, @north_zone_id),
    (@south_reservoir_id, @south_zone_id);

INSERT INTO ZoneSupply (reservoir_id, zone_id, recorded_by_user_id, period_start, period_end, volume_supplied) VALUES
    (@north_reservoir_id, @north_zone_id, @demo_operator_id, '2026-11-01 00:00:00', '2026-12-01 00:00:00', 12500.00),
    (@south_reservoir_id, @south_zone_id, @demo_operator_id, '2026-11-01 00:00:00', '2026-12-01 00:00:00', 9800.00);

INSERT INTO PipeSegment (zone_id, pipe_code, material, length_m, installed_on) VALUES
    (@north_zone_id, 'DEMO-N-001', 'Ductile iron', 420.00, '2020-04-15'),
    (@south_zone_id, 'DEMO-S-001', 'HDPE', 310.00, '2023-02-11');

INSERT INTO MonitoringStation (zone_id, station_name, location_description)
VALUES (@north_zone_id, 'North Monitoring Station', 'Northern service inlet');
SET @north_station_id = LAST_INSERT_ID();
INSERT INTO MonitoringStation (zone_id, station_name, location_description)
VALUES (@south_zone_id, 'South Monitoring Station', 'Southern service inlet');
SET @south_station_id = LAST_INSERT_ID();

INSERT INTO MeasurementType (measurement_name, unit_name) VALUES ('pH', 'pH');
SET @ph_measurement_id = LAST_INSERT_ID();
INSERT INTO MeasurementType (measurement_name, unit_name) VALUES ('Turbidity', 'NTU');
SET @turbidity_measurement_id = LAST_INSERT_ID();

INSERT INTO Sensor (station_id, measurement_type_id, serial_number, installed_on, sensor_status)
VALUES (@north_station_id, @ph_measurement_id, 'DEMO-SN-PH-01', '2025-06-01', 'Active');
SET @ph_sensor_id = LAST_INSERT_ID();
INSERT INTO Sensor (station_id, measurement_type_id, serial_number, installed_on, sensor_status)
VALUES (@south_station_id, @turbidity_measurement_id, 'DEMO-SN-TU-02', '2025-06-02', 'Active');
SET @turbidity_sensor_id = LAST_INSERT_ID();

INSERT INTO SensorReading (sensor_id, reading_value, recorded_at)
VALUES (@ph_sensor_id, 7.2000, '2026-12-17 08:00:00');
SET @normal_reading_id = LAST_INSERT_ID();
INSERT INTO SensorReading (sensor_id, reading_value, recorded_at)
VALUES (@turbidity_sensor_id, 4.8000, '2026-12-17 08:10:00');
SET @abnormal_reading_id = LAST_INSERT_ID();

INSERT INTO WaterSample (station_id, collected_by_user_id, sample_code, collected_at)
VALUES (@north_station_id, @demo_operator_id, 'DEMO-WS-001', '2026-12-17 06:00:00');
SET @north_sample_id = LAST_INSERT_ID();
INSERT INTO WaterSample (station_id, collected_by_user_id, sample_code, collected_at)
VALUES (@south_station_id, @demo_operator_id, 'DEMO-WS-002', '2026-12-17 07:00:00');
SET @south_sample_id = LAST_INSERT_ID();

INSERT INTO SampleResult (water_sample_id, measurement_type_id, result_value, tested_at)
VALUES (@north_sample_id, @ph_measurement_id, 7.2000, '2026-12-17 09:00:00');
SET @normal_sample_result_id = LAST_INSERT_ID();
INSERT INTO SampleResult (water_sample_id, measurement_type_id, result_value, tested_at)
VALUES (@south_sample_id, @turbidity_measurement_id, 4.8000, '2026-12-17 10:00:00');
SET @abnormal_sample_result_id = LAST_INSERT_ID();

INSERT INTO Alert (station_id, sensor_reading_id, sample_result_id, severity, alert_message, alert_status, created_at, resolved_at)
VALUES (@north_station_id, @normal_reading_id, NULL, 'Medium', 'North station pH reading needs review', 'Open', '2026-12-17 08:05:00', NULL);
SET @north_alert_id = LAST_INSERT_ID();
INSERT INTO Alert (station_id, sensor_reading_id, sample_result_id, severity, alert_message, alert_status, created_at, resolved_at)
VALUES (@south_station_id, NULL, @abnormal_sample_result_id, 'Critical', 'High turbidity found in south sample', 'In Progress', '2026-12-17 10:05:00', NULL);
SET @south_alert_id = LAST_INSERT_ID();

INSERT INTO MaintenanceWorkOrder (alert_id, assigned_user_id, work_order_title, work_order_details, work_order_status, opened_at, closed_at) VALUES
    (@north_alert_id, NULL, 'Inspect north station reading', 'Review the pH sensor and confirm its calibration.', 'Open', '2026-12-17 08:30:00', NULL),
    (@south_alert_id, NULL, 'Collect a south station follow-up sample', 'Repeat turbidity testing and inspect the station.', 'Completed', '2026-12-17 10:30:00', '2026-12-17 12:00:00');

INSERT INTO Consumer (user_id, consumer_name, email, phone, service_address)
VALUES (@demo_consumer_user_id, 'Taylor Reed', 'demo.consumer1@waterline.example', '+92 300 1110001', '24 Garden Avenue, North District');
SET @taylor_consumer_id = LAST_INSERT_ID();
INSERT INTO Consumer (user_id, consumer_name, email, phone, service_address)
VALUES (NULL, 'Amina Shah', 'amina@example.com', '+92 300 1110002', '18 Canal Road, South District');
SET @amina_consumer_id = LAST_INSERT_ID();

INSERT INTO WaterMeter (consumer_id, meter_number, installed_on, meter_status)
VALUES (@taylor_consumer_id, 'DEMO-WM-0001', '2025-01-15', 'Active');
SET @taylor_meter_id = LAST_INSERT_ID();
INSERT INTO WaterMeter (consumer_id, meter_number, installed_on, meter_status)
VALUES (@amina_consumer_id, 'DEMO-WM-0002', '2025-01-16', 'Active');

INSERT INTO MeterReading (water_meter_id, reading_value, recorded_at)
VALUES (@taylor_meter_id, 1000.000, '2026-11-01 00:00:00');
SET @opening_meter_reading_id = LAST_INSERT_ID();
INSERT INTO MeterReading (water_meter_id, reading_value, recorded_at)
VALUES (@taylor_meter_id, 1032.500, '2026-12-01 00:00:00');
SET @closing_meter_reading_id = LAST_INSERT_ID();

INSERT INTO WaterTariff (tariff_id, rate_per_unit, currency_code)
VALUES (1, 42.5000, 'PKR');

INSERT INTO WaterBill (consumer_id, water_meter_id, period_start, period_end, opening_reading, closing_reading, usage_units, rate_per_unit, currency_code, amount_due, generated_at) VALUES
    (@taylor_consumer_id, @taylor_meter_id, '2026-11-01 00:00:00', '2026-11-15 00:00:00', 1000.000, 1000.000, 0.000, 42.5000, 'PKR', 0.00, '2026-12-17 11:00:00'),
    (@taylor_consumer_id, @taylor_meter_id, '2026-11-15 00:00:00', '2026-12-01 00:00:00', 1000.000, 1032.500, 32.500, 42.5000, 'PKR', 1381.25, '2026-12-17 11:05:00');

COMMIT;


USE water_monitoring;

START TRANSACTION;

SELECT user_id INTO @demo_admin_id
FROM SystemUser
WHERE role_id = (SELECT role_id FROM Role WHERE role_name = 'Administrator')
ORDER BY user_id
LIMIT 1;

SELECT user_id INTO @demo_operator_id
FROM SystemUser
WHERE username = 'demo_operator';

SELECT user_id INTO @demo_consumer_user_id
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

DELETE FROM SystemUser
WHERE user_id NOT IN (@demo_admin_id, @demo_operator_id, @demo_consumer_user_id);

INSERT INTO WaterSource (water_source_id, source_name, source_type, location_description) VALUES
    (1001, 'North River Intake', 'River', 'North riverbank'),
    (1002, 'South Borefield', 'Groundwater', 'South service area');

INSERT INTO TreatmentPlant (treatment_plant_id, plant_name, location_description) VALUES
    (1011, 'Central Treatment Plant', 'Industrial Road'),
    (1012, 'South Treatment Plant', 'Borefield Road');

INSERT INTO PlantSource (water_source_id, treatment_plant_id, connected_on) VALUES
    (1001, 1011, '2026-01-10'),
    (1002, 1012, '2026-03-12');

INSERT INTO Reservoir (reservoir_id, treatment_plant_id, reservoir_name, capacity_volume) VALUES
    (1021, 1011, 'North Reservoir', 25000.00),
    (1022, 1012, 'South Reservoir', 18500.00);

INSERT INTO DistributionZone (operator_user_id, zone_name, zone_type, location_description)
VALUES (@demo_operator_id, 'North District', 'Residential', 'Northern service area');
SET @north_zone_id = LAST_INSERT_ID();

INSERT INTO DistributionZone (operator_user_id, zone_name, zone_type, location_description)
VALUES (@demo_operator_id, 'South District', 'Commercial', 'Southern service area');
SET @south_zone_id = LAST_INSERT_ID();

INSERT INTO ReservoirZone (reservoir_id, zone_id) VALUES
    (1021, @north_zone_id),
    (1022, @south_zone_id);

INSERT INTO ZoneSupply (zone_supply_id, reservoir_id, zone_id, recorded_by_user_id, period_start, period_end, volume_supplied) VALUES
    (1041, 1021, @north_zone_id, @demo_operator_id, '2026-11-01 00:00:00', '2026-12-01 00:00:00', 12500.00),
    (1042, 1022, @south_zone_id, @demo_operator_id, '2026-11-01 00:00:00', '2026-12-01 00:00:00', 9800.00);

INSERT INTO PipeSegment (pipe_segment_id, zone_id, pipe_code, material, length_m, installed_on) VALUES
    (1051, @north_zone_id, 'DEMO-N-001', 'Ductile iron', 420.00, '2020-04-15'),
    (1052, @south_zone_id, 'DEMO-S-001', 'HDPE', 310.00, '2023-02-11');

INSERT INTO MonitoringStation (station_id, zone_id, station_name, location_description) VALUES
    (1061, @north_zone_id, 'North Monitoring Station', 'Northern service inlet'),
    (1062, @south_zone_id, 'South Monitoring Station', 'Southern service inlet');

INSERT INTO MeasurementType (measurement_type_id, measurement_name, unit_name) VALUES
    (1071, 'pH', 'pH'),
    (1072, 'Turbidity', 'NTU');

INSERT INTO Sensor (sensor_id, station_id, measurement_type_id, serial_number, installed_on, sensor_status) VALUES
    (1081, 1061, 1071, 'DEMO-SN-PH-01', '2025-06-01', 'Active'),
    (1082, 1062, 1072, 'DEMO-SN-TU-02', '2025-06-02', 'Active');

INSERT INTO SensorReading (sensor_reading_id, sensor_id, reading_value, recorded_at) VALUES
    (1091, 1081, 7.2000, '2026-12-17 08:00:00'),
    (1092, 1082, 4.8000, '2026-12-17 08:10:00');

INSERT INTO WaterSample (water_sample_id, station_id, collected_by_user_id, sample_code, collected_at) VALUES
    (1101, 1061, @demo_operator_id, 'DEMO-WS-001', '2026-12-17 06:00:00'),
    (1102, 1062, @demo_operator_id, 'DEMO-WS-002', '2026-12-17 07:00:00');

INSERT INTO SampleResult (sample_result_id, water_sample_id, measurement_type_id, result_value, tested_at) VALUES
    (1111, 1101, 1071, 7.2000, '2026-12-17 09:00:00'),
    (1112, 1102, 1072, 4.8000, '2026-12-17 10:00:00');

INSERT INTO Alert (alert_id, station_id, sensor_reading_id, sample_result_id, severity, alert_message, alert_status, created_at, resolved_at) VALUES
    (1121, 1061, 1091, NULL, 'Medium', 'North station pH reading needs review', 'Open', '2026-12-17 08:05:00', NULL),
    (1122, 1062, NULL, 1112, 'Critical', 'High turbidity found in south sample', 'In Progress', '2026-12-17 10:05:00', NULL);

INSERT INTO MaintenanceWorkOrder (work_order_id, alert_id, assigned_user_id, work_order_title, work_order_details, work_order_status, opened_at, closed_at) VALUES
    (1131, 1121, NULL, 'Inspect north station reading', 'Review the pH sensor and confirm its calibration.', 'Open', '2026-12-17 08:30:00', NULL),
    (1132, 1122, NULL, 'Collect a south station follow-up sample', 'Repeat turbidity testing and inspect the station.', 'Completed', '2026-12-17 10:30:00', '2026-12-17 12:00:00');

INSERT INTO Consumer (consumer_id, user_id, consumer_name, email, phone, service_address) VALUES
    (1141, @demo_consumer_user_id, 'Taylor Reed', 'demo.consumer1@waterline.example', '+92 300 1110001', '24 Garden Avenue, North District'),
    (1142, NULL, 'Amina Shah', 'amina@example.com', '+92 300 1110002', '18 Canal Road, South District');

INSERT INTO WaterMeter (water_meter_id, consumer_id, meter_number, installed_on, meter_status) VALUES
    (1151, 1141, 'DEMO-WM-0001', '2025-01-15', 'Active'),
    (1152, 1142, 'DEMO-WM-0002', '2025-01-16', 'Active');

INSERT INTO MeterReading (meter_reading_id, water_meter_id, reading_value, recorded_at) VALUES
    (1161, 1151, 1000.000, '2026-11-01 00:00:00'),
    (1162, 1151, 1032.500, '2026-12-01 00:00:00');

INSERT INTO WaterTariff (tariff_id, rate_per_unit, currency_code) VALUES
    (1, 42.5000, 'PKR');

INSERT INTO WaterBill (bill_id, consumer_id, water_meter_id, period_start, period_end, opening_reading, closing_reading, usage_units, rate_per_unit, currency_code, amount_due, generated_at) VALUES
    (1171, 1141, 1151, '2026-11-01 00:00:00', '2026-11-15 00:00:00', 1000.000, 1000.000, 0.000, 42.5000, 'PKR', 0.00, '2026-12-17 11:00:00'),
    (1172, 1141, 1151, '2026-11-15 00:00:00', '2026-12-01 00:00:00', 1000.000, 1032.500, 32.500, 42.5000, 'PKR', 1381.25, '2026-12-17 11:05:00');

COMMIT;


-- Select the project database before creating views.
USE water_monitoring;

-- Show readings with their sensor, station, measurement, and zone details.
CREATE OR REPLACE VIEW vw_sensor_readings AS
SELECT
    sr.sensor_reading_id,
    sr.recorded_at,
    sr.reading_value,
    s.sensor_id,
    s.serial_number,
    st.station_id,
    st.station_name,
    z.zone_id,
    z.zone_name,
    mt.measurement_name,
    mt.unit_name
FROM SensorReading AS sr
JOIN Sensor AS s ON s.sensor_id = sr.sensor_id
JOIN MonitoringStation AS st ON st.station_id = s.station_id
JOIN MeasurementType AS mt ON mt.measurement_type_id = s.measurement_type_id
LEFT JOIN DistributionZone AS z ON z.zone_id = st.zone_id;

-- Show each sample test together with the sample station and test unit.
CREATE OR REPLACE VIEW vw_sample_results AS
SELECT
    r.sample_result_id,
    ws.water_sample_id,
    ws.sample_code,
    ws.collected_at,
    st.station_name,
    mt.measurement_name,
    r.result_value,
    mt.unit_name,
    r.tested_at
FROM SampleResult AS r
JOIN WaterSample AS ws ON ws.water_sample_id = r.water_sample_id
JOIN MonitoringStation AS st ON st.station_id = ws.station_id
JOIN MeasurementType AS mt ON mt.measurement_type_id = r.measurement_type_id;

-- Show consumers and the latest cumulative reading for each meter.
CREATE OR REPLACE VIEW vw_latest_meter_reading AS
SELECT
    c.consumer_id,
    c.consumer_name,
    wm.water_meter_id,
    wm.meter_number,
    mr.reading_value,
    mr.recorded_at
FROM Consumer AS c
JOIN WaterMeter AS wm ON wm.consumer_id = c.consumer_id
LEFT JOIN MeterReading AS mr ON mr.water_meter_id = wm.water_meter_id
    AND mr.recorded_at = (
        SELECT MAX(mr2.recorded_at)
        FROM MeterReading AS mr2
        WHERE mr2.water_meter_id = wm.water_meter_id
    );

-- Show open maintenance work with its alert and assigned employee.
CREATE OR REPLACE VIEW vw_open_work_orders AS
SELECT
    wo.work_order_id,
    wo.work_order_title,
    wo.work_order_status,
    wo.opened_at,
    a.alert_id,
    a.severity,
    st.station_name,
    u.username AS assigned_username
FROM MaintenanceWorkOrder AS wo
JOIN Alert AS a ON a.alert_id = wo.alert_id
JOIN MonitoringStation AS st ON st.station_id = a.station_id
LEFT JOIN SystemUser AS u ON u.user_id = wo.assigned_user_id
WHERE wo.work_order_status IN ('Open', 'In Progress');

-- Show the total amount supplied to each zone.
CREATE OR REPLACE VIEW vw_zone_supply_summary AS
SELECT
    z.zone_id,
    z.zone_name,
    COUNT(zs.zone_supply_id) AS supply_record_count,
    COALESCE(SUM(zs.volume_supplied), 0) AS total_volume_supplied
FROM DistributionZone AS z
LEFT JOIN ZoneSupply AS zs ON zs.zone_id = z.zone_id
GROUP BY z.zone_id, z.zone_name;

-- Show meter usage between consecutive readings when a previous reading exists.
CREATE OR REPLACE VIEW vw_meter_usage AS
SELECT
    readings.consumer_id,
    readings.consumer_name,
    readings.water_meter_id,
    readings.meter_number,
    readings.recorded_at,
    readings.reading_value,
    fn_meter_usage(
        readings.reading_value,
        LAG(readings.reading_value) OVER (
            PARTITION BY readings.water_meter_id
            ORDER BY readings.recorded_at
        )
    ) AS usage_since_previous_reading
FROM (
    SELECT
        c.consumer_id,
        c.consumer_name,
        wm.water_meter_id,
        wm.meter_number,
        mr.recorded_at,
        mr.reading_value
    FROM Consumer AS c
    JOIN WaterMeter AS wm ON wm.consumer_id = c.consumer_id
    JOIN MeterReading AS mr ON mr.water_meter_id = wm.water_meter_id
) AS readings;

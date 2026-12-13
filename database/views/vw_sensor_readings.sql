-- Show sensor readings with their station, zone, measurement, and unit.
USE water_monitoring;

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

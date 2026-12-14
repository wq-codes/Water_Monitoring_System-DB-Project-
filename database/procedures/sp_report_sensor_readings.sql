-- Return sensor readings for an optional station and date range.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_report_sensor_readings;
DELIMITER $$
CREATE PROCEDURE sp_report_sensor_readings(
    IN p_station_id INT UNSIGNED,
    IN p_from_time DATETIME,
    IN p_to_time DATETIME
)
BEGIN
    -- Join the related tables and calculate the average for the selected report.
    SELECT
        sr.sensor_reading_id,
        sr.recorded_at,
        sr.reading_value,
        st.station_name,
        mt.measurement_name,
        mt.unit_name,
        (SELECT AVG(sr2.reading_value)
         FROM SensorReading AS sr2
         JOIN Sensor AS s2 ON s2.sensor_id = sr2.sensor_id
         WHERE (p_station_id IS NULL OR s2.station_id = p_station_id)
           AND s2.measurement_type_id = s.measurement_type_id
           AND (p_from_time IS NULL OR sr2.recorded_at >= p_from_time)
           AND (p_to_time IS NULL OR sr2.recorded_at <= p_to_time)) AS average_reading
    FROM SensorReading AS sr
    JOIN Sensor AS s ON s.sensor_id = sr.sensor_id
    JOIN MonitoringStation AS st ON st.station_id = s.station_id
    JOIN MeasurementType AS mt ON mt.measurement_type_id = s.measurement_type_id
    WHERE (p_station_id IS NULL OR st.station_id = p_station_id)
      AND (p_from_time IS NULL OR sr.recorded_at >= p_from_time)
      AND (p_to_time IS NULL OR sr.recorded_at <= p_to_time)
    ORDER BY sr.recorded_at DESC;
END$$
DELIMITER ;

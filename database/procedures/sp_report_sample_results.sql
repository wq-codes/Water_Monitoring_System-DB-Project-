-- Return water quality test results for an optional station, test, and date range.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_report_sample_results;
DELIMITER $$
CREATE PROCEDURE sp_report_sample_results(
    IN p_station_id INT UNSIGNED,
    IN p_measurement_type_id INT UNSIGNED,
    IN p_from_time DATETIME,
    IN p_to_time DATETIME
)
BEGIN
    -- Join each test result to its sample, station, and measurement unit.
    SELECT
        ws.water_sample_id,
        ws.sample_code,
        ws.collected_at,
        st.station_name,
        mt.measurement_name,
        sr.result_value,
        mt.unit_name,
        sr.tested_at
    FROM SampleResult AS sr
    JOIN WaterSample AS ws ON ws.water_sample_id = sr.water_sample_id
    JOIN MonitoringStation AS st ON st.station_id = ws.station_id
    JOIN MeasurementType AS mt ON mt.measurement_type_id = sr.measurement_type_id
    WHERE (p_station_id IS NULL OR st.station_id = p_station_id)
      AND (p_measurement_type_id IS NULL OR mt.measurement_type_id = p_measurement_type_id)
      AND (p_from_time IS NULL OR sr.tested_at >= p_from_time)
      AND (p_to_time IS NULL OR sr.tested_at <= p_to_time)
    ORDER BY sr.tested_at DESC;
END$$
DELIMITER ;

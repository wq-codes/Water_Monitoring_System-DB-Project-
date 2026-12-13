-- Show each water sample test with the station and measurement unit.
USE water_monitoring;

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

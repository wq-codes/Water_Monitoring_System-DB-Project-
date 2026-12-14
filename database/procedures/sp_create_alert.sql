-- Create an alert linked to a reading or sample result.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_create_alert;
DELIMITER $$
CREATE PROCEDURE sp_create_alert(
    IN p_station_id INT UNSIGNED,
    IN p_sensor_reading_id BIGINT UNSIGNED,
    IN p_sample_result_id BIGINT UNSIGNED,
    IN p_severity VARCHAR(20),
    IN p_alert_message VARCHAR(500)
)
BEGIN
    DECLARE v_source_count INT DEFAULT 0;

    -- Check that the station matches the supplied sensor reading or sample result.
    IF p_sensor_reading_id IS NOT NULL AND p_sample_result_id IS NULL THEN
        SELECT COUNT(*) INTO v_source_count
        FROM SensorReading AS sr
        JOIN Sensor AS s ON s.sensor_id = sr.sensor_id
        WHERE sr.sensor_reading_id = p_sensor_reading_id
          AND s.station_id = p_station_id;
    ELSEIF p_sensor_reading_id IS NULL AND p_sample_result_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_source_count
        FROM SampleResult AS r
        JOIN WaterSample AS ws ON ws.water_sample_id = r.water_sample_id
        WHERE r.sample_result_id = p_sample_result_id
          AND ws.station_id = p_station_id;
    END IF;

    IF v_source_count = 0 THEN
        SELECT 'Choose one valid reading or result from the selected station' AS result;
    ELSE
        -- The table check constraint also requires exactly one alert source.
        INSERT INTO Alert (station_id, sensor_reading_id, sample_result_id, severity, alert_message)
        VALUES (p_station_id, p_sensor_reading_id, p_sample_result_id, TRIM(p_severity), TRIM(p_alert_message));

        SELECT LAST_INSERT_ID() AS alert_id;
    END IF;
END$$
DELIMITER ;

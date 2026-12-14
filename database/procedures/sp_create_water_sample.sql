-- Create a collected water sample before adding its test results.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_create_water_sample;
DELIMITER $$
CREATE PROCEDURE sp_create_water_sample(
    IN p_station_id INT UNSIGNED,
    IN p_collected_by_user_id INT UNSIGNED,
    IN p_sample_code VARCHAR(80),
    IN p_collected_at DATETIME
)
BEGIN
    -- Use the supplied collection time, or the current time.
    INSERT INTO WaterSample (station_id, collected_by_user_id, sample_code, collected_at)
    VALUES (p_station_id, p_collected_by_user_id, TRIM(p_sample_code), IFNULL(p_collected_at, NOW()));

    SELECT LAST_INSERT_ID() AS water_sample_id;
END$$
DELIMITER ;

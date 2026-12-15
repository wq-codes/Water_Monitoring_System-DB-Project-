USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_sample_result;
DELIMITER //
CREATE PROCEDURE sp_add_sample_result(
    IN p_water_sample_id BIGINT UNSIGNED,
    IN p_measurement_type_id INT UNSIGNED,
    IN p_result_value DECIMAL(14, 4),
    IN p_tested_at DATETIME
)
BEGIN
    INSERT INTO SampleResult (water_sample_id, measurement_type_id, result_value, tested_at)
    VALUES (p_water_sample_id, p_measurement_type_id, p_result_value, IFNULL(p_tested_at, NOW()));

    SELECT LAST_INSERT_ID() AS sample_result_id;
END//
DELIMITER ;

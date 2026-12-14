-- Add a pipeline segment to a distribution zone.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_pipe_segment;
DELIMITER $$
CREATE PROCEDURE sp_add_pipe_segment(
    IN p_zone_id INT UNSIGNED,
    IN p_pipe_code VARCHAR(60),
    IN p_material VARCHAR(60),
    IN p_length_m DECIMAL(10, 2),
    IN p_installed_on DATE
)
BEGIN
    INSERT INTO PipeSegment (zone_id, pipe_code, material, length_m, installed_on)
    VALUES (p_zone_id, TRIM(p_pipe_code), TRIM(p_material), p_length_m, p_installed_on);

    SELECT LAST_INSERT_ID() AS pipe_segment_id;
END$$
DELIMITER ;

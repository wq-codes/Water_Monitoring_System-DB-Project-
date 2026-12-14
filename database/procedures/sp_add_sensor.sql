-- Add a sensor to a monitoring station.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_add_sensor;
DELIMITER $$
CREATE PROCEDURE sp_add_sensor(
    IN p_station_id INT UNSIGNED,
    IN p_measurement_type_id INT UNSIGNED,
    IN p_serial_number VARCHAR(100),
    IN p_installed_on DATE
)
BEGIN
    INSERT INTO Sensor (station_id, measurement_type_id, serial_number, installed_on)
    VALUES (p_station_id, p_measurement_type_id, TRIM(p_serial_number), p_installed_on);

    SELECT LAST_INSERT_ID() AS sensor_id;
END$$
DELIMITER ;

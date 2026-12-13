-- Select the project database before creating stored procedures.
USE water_monitoring;

-- Remove earlier versions so this setup can recreate the procedures.
DROP PROCEDURE IF EXISTS sp_register_consumer;
DROP PROCEDURE IF EXISTS sp_add_sensor_reading;
DROP PROCEDURE IF EXISTS sp_add_sample_result;
DROP PROCEDURE IF EXISTS sp_create_alert;
DROP PROCEDURE IF EXISTS sp_create_work_order;
DROP PROCEDURE IF EXISTS sp_add_meter_reading;
DROP PROCEDURE IF EXISTS sp_report_sensor_readings;
DROP PROCEDURE IF EXISTS sp_report_zone_supply;
DROP PROCEDURE IF EXISTS sp_report_consumer_usage;

DELIMITER $$

-- Register a consumer with the fixed Consumer role and create a linked profile.
CREATE PROCEDURE sp_register_consumer(
    IN p_username VARCHAR(80),
    IN p_email VARCHAR(254),
    IN p_password_hash VARCHAR(255),
    IN p_consumer_name VARCHAR(150),
    IN p_phone VARCHAR(40),
    IN p_service_address VARCHAR(255)
)
BEGIN
    DECLARE v_role_id INT UNSIGNED DEFAULT NULL;
    DECLARE v_user_id INT UNSIGNED DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Find the fixed public registration role; the caller cannot choose a role.
    SELECT role_id INTO v_role_id
    FROM Role
    WHERE role_name = 'Consumer'
    LIMIT 1;

    IF v_role_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Consumer role is not configured';
    END IF;

    -- Create both related rows as one transaction.
    START TRANSACTION;

    INSERT INTO SystemUser (role_id, username, email, password_hash)
    VALUES (v_role_id, LOWER(TRIM(p_username)), LOWER(TRIM(p_email)), p_password_hash);

    SET v_user_id = LAST_INSERT_ID();

    INSERT INTO Consumer (user_id, consumer_name, email, phone, service_address)
    VALUES (
        v_user_id,
        TRIM(p_consumer_name),
        LOWER(TRIM(p_email)),
        NULLIF(TRIM(p_phone), ''),
        TRIM(p_service_address)
    );

    COMMIT;

    -- Return the new account and consumer profile identifiers.
    SELECT v_user_id AS user_id, LAST_INSERT_ID() AS consumer_id;
END$$

-- Add a sensor reading submitted by an operator frontend.
CREATE PROCEDURE sp_add_sensor_reading(
    IN p_sensor_id INT UNSIGNED,
    IN p_reading_value DECIMAL(14, 4),
    IN p_recorded_at DATETIME
)
BEGIN
    -- Use the supplied time or the current database time if it is missing.
    INSERT INTO SensorReading (sensor_id, reading_value, recorded_at)
    VALUES (p_sensor_id, p_reading_value, COALESCE(p_recorded_at, CURRENT_TIMESTAMP));

    SELECT LAST_INSERT_ID() AS sensor_reading_id;
END$$

-- Add a test result submitted for a collected water sample.
CREATE PROCEDURE sp_add_sample_result(
    IN p_water_sample_id BIGINT UNSIGNED,
    IN p_measurement_type_id INT UNSIGNED,
    IN p_result_value DECIMAL(14, 4),
    IN p_tested_at DATETIME
)
BEGIN
    -- Use the supplied test time or the current database time.
    INSERT INTO SampleResult (water_sample_id, measurement_type_id, result_value, tested_at)
    VALUES (
        p_water_sample_id,
        p_measurement_type_id,
        p_result_value,
        COALESCE(p_tested_at, CURRENT_TIMESTAMP)
    );

    SELECT LAST_INSERT_ID() AS sample_result_id;
END$$

-- Create an alert from exactly one sensor reading or sample test result.
CREATE PROCEDURE sp_create_alert(
    IN p_station_id INT UNSIGNED,
    IN p_sensor_reading_id BIGINT UNSIGNED,
    IN p_sample_result_id BIGINT UNSIGNED,
    IN p_severity VARCHAR(20),
    IN p_alert_message VARCHAR(500)
)
BEGIN
    -- The table check constraint enforces that one and only one source is supplied.
    INSERT INTO Alert (
        station_id, sensor_reading_id, sample_result_id, severity, alert_message
    )
    VALUES (
        p_station_id,
        p_sensor_reading_id,
        p_sample_result_id,
        TRIM(p_severity),
        TRIM(p_alert_message)
    );

    SELECT LAST_INSERT_ID() AS alert_id;
END$$

-- Open a maintenance work order for an alert.
CREATE PROCEDURE sp_create_work_order(
    IN p_alert_id BIGINT UNSIGNED,
    IN p_assigned_user_id INT UNSIGNED,
    IN p_work_order_title VARCHAR(150),
    IN p_work_order_details VARCHAR(1000)
)
BEGIN
    -- The employee assignment may be empty until an administrator assigns it.
    INSERT INTO MaintenanceWorkOrder (
        alert_id, assigned_user_id, work_order_title, work_order_details
    )
    VALUES (
        p_alert_id,
        p_assigned_user_id,
        TRIM(p_work_order_title),
        NULLIF(TRIM(p_work_order_details), '')
    );

    SELECT LAST_INSERT_ID() AS work_order_id;
END$$

-- Add a cumulative meter reading submitted by an authorized employee.
CREATE PROCEDURE sp_add_meter_reading(
    IN p_water_meter_id INT UNSIGNED,
    IN p_reading_value DECIMAL(14, 3),
    IN p_recorded_at DATETIME
)
BEGIN
    -- Use the supplied time or the current database time.
    INSERT INTO MeterReading (water_meter_id, reading_value, recorded_at)
    VALUES (p_water_meter_id, p_reading_value, COALESCE(p_recorded_at, CURRENT_TIMESTAMP));

    SELECT LAST_INSERT_ID() AS meter_reading_id;
END$$

-- Return sensor readings for an optional station and date range.
CREATE PROCEDURE sp_report_sensor_readings(
    IN p_station_id INT UNSIGNED,
    IN p_from_time DATETIME,
    IN p_to_time DATETIME
)
BEGIN
    -- Filter the joined reading view and include the average for the same selection.
    SELECT
        readings.*,
        (
            SELECT AVG(selected_reading.reading_value)
            FROM vw_sensor_readings AS selected_reading
            WHERE (p_station_id IS NULL OR selected_reading.station_id = p_station_id)
              AND (p_from_time IS NULL OR selected_reading.recorded_at >= p_from_time)
              AND (p_to_time IS NULL OR selected_reading.recorded_at <= p_to_time)
        ) AS average_reading_in_report
    FROM vw_sensor_readings AS readings
    WHERE (p_station_id IS NULL OR readings.station_id = p_station_id)
      AND (p_from_time IS NULL OR readings.recorded_at >= p_from_time)
      AND (p_to_time IS NULL OR readings.recorded_at <= p_to_time)
    ORDER BY readings.recorded_at DESC;
END$$

-- Return total supplied water for an optional zone and date range.
CREATE PROCEDURE sp_report_zone_supply(
    IN p_zone_id INT UNSIGNED,
    IN p_from_time DATETIME,
    IN p_to_time DATETIME
)
BEGIN
    -- Join zones to supply records and summarize the selected period.
    SELECT
        z.zone_id,
        z.zone_name,
        COUNT(zs.zone_supply_id) AS supply_record_count,
        COALESCE(SUM(zs.volume_supplied), 0) AS total_volume_supplied
    FROM DistributionZone AS z
    LEFT JOIN ZoneSupply AS zs ON zs.zone_id = z.zone_id
        AND (p_from_time IS NULL OR zs.period_start >= p_from_time)
        AND (p_to_time IS NULL OR zs.period_end <= p_to_time)
    WHERE p_zone_id IS NULL OR z.zone_id = p_zone_id
    GROUP BY z.zone_id, z.zone_name
    ORDER BY z.zone_name;
END$$

-- Return consumer meter usage for an optional consumer and date range.
CREATE PROCEDURE sp_report_consumer_usage(
    IN p_consumer_id INT UNSIGNED,
    IN p_from_time DATETIME,
    IN p_to_time DATETIME
)
BEGIN
    -- Use the meter usage view and show the total usage per consumer and meter.
    SELECT
        usage_rows.consumer_id,
        usage_rows.consumer_name,
        usage_rows.water_meter_id,
        usage_rows.meter_number,
        MIN(usage_rows.recorded_at) AS first_reading_time,
        MAX(usage_rows.recorded_at) AS last_reading_time,
        COALESCE(SUM(usage_rows.usage_since_previous_reading), 0) AS total_usage
    FROM vw_meter_usage AS usage_rows
    WHERE (p_consumer_id IS NULL OR usage_rows.consumer_id = p_consumer_id)
      AND (p_from_time IS NULL OR usage_rows.recorded_at >= p_from_time)
      AND (p_to_time IS NULL OR usage_rows.recorded_at <= p_to_time)
    GROUP BY
        usage_rows.consumer_id,
        usage_rows.consumer_name,
        usage_rows.water_meter_id,
        usage_rows.meter_number
    ORDER BY usage_rows.consumer_name, usage_rows.meter_number;
END$$

DELIMITER ;

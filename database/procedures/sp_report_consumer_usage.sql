-- Return meter reading details for an optional consumer and date range.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_report_consumer_usage;
DELIMITER $$
CREATE PROCEDURE sp_report_consumer_usage(
    IN p_consumer_id INT UNSIGNED,
    IN p_from_time DATETIME,
    IN p_to_time DATETIME
)
BEGIN
    -- Join consumers to meters and readings for a simple usage report.
    SELECT
        c.consumer_id,
        c.consumer_name,
        wm.meter_number,
        mr.recorded_at,
        mr.reading_value,
        (SELECT previous_reading.reading_value
         FROM MeterReading AS previous_reading
         WHERE previous_reading.water_meter_id = mr.water_meter_id
           AND previous_reading.recorded_at < mr.recorded_at
         ORDER BY previous_reading.recorded_at DESC
         LIMIT 1) AS previous_reading,
        fn_meter_usage(
            mr.reading_value,
            (SELECT previous_reading.reading_value
             FROM MeterReading AS previous_reading
             WHERE previous_reading.water_meter_id = mr.water_meter_id
               AND previous_reading.recorded_at < mr.recorded_at
             ORDER BY previous_reading.recorded_at DESC
             LIMIT 1)
        ) AS usage_since_previous_reading
    FROM Consumer AS c
    JOIN WaterMeter AS wm ON wm.consumer_id = c.consumer_id
    JOIN MeterReading AS mr ON mr.water_meter_id = wm.water_meter_id
    WHERE (p_consumer_id IS NULL OR c.consumer_id = p_consumer_id)
      AND (p_from_time IS NULL OR mr.recorded_at >= p_from_time)
      AND (p_to_time IS NULL OR mr.recorded_at <= p_to_time)
    ORDER BY c.consumer_name, mr.recorded_at;
END$$
DELIMITER ;

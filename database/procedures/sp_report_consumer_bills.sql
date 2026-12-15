-- Return generated bills for an optional consumer and date range.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_report_consumer_bills;
DELIMITER $$
CREATE PROCEDURE sp_report_consumer_bills(
    IN p_consumer_id INT UNSIGNED,
    IN p_from_time DATETIME,
    IN p_to_time DATETIME
)
BEGIN
    -- Show the bill amount and the readings/rate used to calculate it.
    SELECT
        b.bill_id,
        c.consumer_id,
        c.consumer_name,
        wm.meter_number,
        b.period_start,
        b.period_end,
        b.opening_reading,
        b.closing_reading,
        b.usage_units,
        b.rate_per_unit,
        b.currency_code,
        b.amount_due,
        b.generated_at
    FROM WaterBill AS b
    JOIN Consumer AS c ON c.consumer_id = b.consumer_id
    JOIN WaterMeter AS wm ON wm.water_meter_id = b.water_meter_id
    WHERE (p_consumer_id IS NULL OR b.consumer_id = p_consumer_id)
      AND (p_from_time IS NULL OR b.period_start >= p_from_time)
      AND (p_to_time IS NULL OR b.period_end <= p_to_time)
    ORDER BY b.period_start DESC, c.consumer_name;
END$$
DELIMITER ;

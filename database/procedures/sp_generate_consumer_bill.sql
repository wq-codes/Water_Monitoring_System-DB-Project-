-- Generate one bill using meter readings and the current flat tariff.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_generate_consumer_bill;
DELIMITER $$
CREATE PROCEDURE sp_generate_consumer_bill(
    IN p_water_meter_id INT UNSIGNED,
    IN p_period_start DATETIME,
    IN p_period_end DATETIME
)
BEGIN
    DECLARE v_meter_count INT DEFAULT 0;
    DECLARE v_tariff_count INT DEFAULT 0;
    DECLARE v_bill_count INT DEFAULT 0;
    DECLARE v_overlap_count INT DEFAULT 0;
    DECLARE v_consumer_id INT UNSIGNED DEFAULT NULL;
    DECLARE v_opening_reading DECIMAL(14, 3) DEFAULT NULL;
    DECLARE v_closing_reading DECIMAL(14, 3) DEFAULT NULL;
    DECLARE v_usage_units DECIMAL(14, 3) DEFAULT NULL;
    DECLARE v_rate_per_unit DECIMAL(12, 4) DEFAULT NULL;
    DECLARE v_currency_code CHAR(3) DEFAULT NULL;
    DECLARE v_amount_due DECIMAL(16, 2) DEFAULT NULL;

    -- Check the period and meter before calculating.
    SELECT COUNT(*) INTO v_meter_count
    FROM WaterMeter
    WHERE water_meter_id = p_water_meter_id;

    IF p_period_start IS NULL OR p_period_end IS NULL OR p_period_end <= p_period_start THEN
        SELECT 'The billing period is not valid' AS result;
    ELSEIF v_meter_count = 0 THEN
        SELECT 'Water meter not found' AS result;
    ELSE
        SELECT consumer_id INTO v_consumer_id
        FROM WaterMeter
        WHERE water_meter_id = p_water_meter_id;

        -- Do not create a second bill for the same meter and period.
        SELECT COUNT(*) INTO v_bill_count
        FROM WaterBill
        WHERE water_meter_id = p_water_meter_id
          AND period_start = p_period_start
          AND period_end = p_period_end;

        -- Prevent billing the same time range twice with different period boundaries.
        SELECT COUNT(*) INTO v_overlap_count
        FROM WaterBill
        WHERE water_meter_id = p_water_meter_id
          AND p_period_start < period_end
          AND p_period_end > period_start;

        SELECT COUNT(*) INTO v_tariff_count
        FROM WaterTariff
        WHERE tariff_id = 1;

        IF v_bill_count > 0 THEN
            SELECT 'A bill already exists for this meter and period' AS result;
        ELSEIF v_overlap_count > 0 THEN
            SELECT 'The billing period overlaps an existing bill' AS result;
        ELSEIF v_tariff_count = 0 THEN
            SELECT 'Set a water tariff before generating bills' AS result;
        ELSE
            -- Use the last reading at or before each period boundary.
            SET v_opening_reading = (
                SELECT mr.reading_value
                FROM MeterReading AS mr
                WHERE mr.water_meter_id = p_water_meter_id
                  AND mr.recorded_at <= p_period_start
                ORDER BY mr.recorded_at DESC
                LIMIT 1
            );

            SET v_closing_reading = (
                SELECT mr.reading_value
                FROM MeterReading AS mr
                WHERE mr.water_meter_id = p_water_meter_id
                  AND mr.recorded_at <= p_period_end
                ORDER BY mr.recorded_at DESC
                LIMIT 1
            );

            IF v_opening_reading IS NULL OR v_closing_reading IS NULL THEN
                SELECT 'Meter readings are required at or before both period boundaries' AS result;
            ELSEIF v_closing_reading < v_opening_reading THEN
                SELECT 'Closing reading is lower than the opening reading' AS result;
            ELSE
                SELECT rate_per_unit, currency_code
                INTO v_rate_per_unit, v_currency_code
                FROM WaterTariff
                WHERE tariff_id = 1;

                SET v_usage_units = v_closing_reading - v_opening_reading;
                SET v_amount_due = ROUND(v_usage_units * v_rate_per_unit, 2);

                INSERT INTO WaterBill (
                    consumer_id, water_meter_id, period_start, period_end,
                    opening_reading, closing_reading, usage_units,
                    rate_per_unit, currency_code, amount_due
                )
                VALUES (
                    v_consumer_id, p_water_meter_id, p_period_start, p_period_end,
                    v_opening_reading, v_closing_reading, v_usage_units,
                    v_rate_per_unit, v_currency_code, v_amount_due
                );

                SELECT
                    LAST_INSERT_ID() AS bill_id,
                    v_usage_units AS usage_units,
                    v_rate_per_unit AS rate_per_unit,
                    v_currency_code AS currency_code,
                    v_amount_due AS amount_due;
            END IF;
        END IF;
    END IF;
END$$
DELIMITER ;

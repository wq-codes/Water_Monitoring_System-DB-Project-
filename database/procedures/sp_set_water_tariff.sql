-- Set or update the current flat rate and its currency.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_set_water_tariff;
DELIMITER $$
CREATE PROCEDURE sp_set_water_tariff(
    IN p_rate_per_unit DECIMAL(12, 4),
    IN p_currency_code CHAR(3)
)
BEGIN
    DECLARE v_tariff_count INT DEFAULT 0;

    -- A rate cannot be negative and the currency must use a three-letter code.
    IF p_rate_per_unit < 0 OR CHAR_LENGTH(TRIM(p_currency_code)) <> 3 THEN
        SELECT 'Enter a non-negative rate and a three-letter currency code' AS result;
    ELSE
        SELECT COUNT(*) INTO v_tariff_count
        FROM WaterTariff
        WHERE tariff_id = 1;

        IF v_tariff_count = 0 THEN
            INSERT INTO WaterTariff (tariff_id, rate_per_unit, currency_code)
            VALUES (1, p_rate_per_unit, UPPER(TRIM(p_currency_code)));
        ELSE
            UPDATE WaterTariff
            SET rate_per_unit = p_rate_per_unit,
                currency_code = UPPER(TRIM(p_currency_code))
            WHERE tariff_id = 1;
        END IF;

        SELECT rate_per_unit, currency_code
        FROM WaterTariff
        WHERE tariff_id = 1;
    END IF;
END$$
DELIMITER ;

-- Store the one current flat water rate used for bill calculation.
USE water_monitoring;

CREATE TABLE IF NOT EXISTS WaterTariff (
    tariff_id TINYINT UNSIGNED NOT NULL,
    rate_per_unit DECIMAL(12, 4) NOT NULL,
    currency_code CHAR(3) NOT NULL,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT water_tariff_id_is_primary_key PRIMARY KEY (tariff_id),
    CONSTRAINT water_tariff_only_one_current_row CHECK (tariff_id = 1),
    CONSTRAINT water_tariff_rate_must_not_be_negative CHECK (rate_per_unit >= 0)
) ENGINE = InnoDB;

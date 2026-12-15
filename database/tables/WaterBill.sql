-- Store a bill and the meter/rate values used to calculate it.
USE water_monitoring;

CREATE TABLE IF NOT EXISTS WaterBill (
    bill_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    consumer_id INT UNSIGNED NOT NULL,
    water_meter_id INT UNSIGNED NOT NULL,
    period_start DATETIME NOT NULL,
    period_end DATETIME NOT NULL,
    opening_reading DECIMAL(14, 3) NOT NULL,
    closing_reading DECIMAL(14, 3) NOT NULL,
    usage_units DECIMAL(14, 3) NOT NULL,
    rate_per_unit DECIMAL(12, 4) NOT NULL,
    currency_code CHAR(3) NOT NULL,
    amount_due DECIMAL(16, 2) NOT NULL,
    generated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT water_bill_id_is_primary_key PRIMARY KEY (bill_id),
    CONSTRAINT water_bill_meter_period_must_be_unique UNIQUE (water_meter_id, period_start, period_end),
    CONSTRAINT water_bill_consumer_must_exist FOREIGN KEY (consumer_id)
        REFERENCES Consumer (consumer_id),
    CONSTRAINT water_bill_meter_must_exist FOREIGN KEY (water_meter_id)
        REFERENCES WaterMeter (water_meter_id),
    CONSTRAINT water_bill_period_must_be_valid CHECK (period_end > period_start),
    CONSTRAINT water_bill_readings_must_be_valid CHECK (closing_reading >= opening_reading),
    CONSTRAINT water_bill_usage_must_not_be_negative CHECK (usage_units >= 0),
    CONSTRAINT water_bill_rate_must_not_be_negative CHECK (rate_per_unit >= 0),
    CONSTRAINT water_bill_amount_must_not_be_negative CHECK (amount_due >= 0)
) ENGINE = InnoDB;

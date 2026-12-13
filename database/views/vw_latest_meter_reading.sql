-- Show consumers and the latest reading for each meter.
USE water_monitoring;

CREATE OR REPLACE VIEW vw_latest_meter_reading AS
SELECT
    c.consumer_id,
    c.consumer_name,
    wm.water_meter_id,
    wm.meter_number,
    mr.reading_value,
    mr.recorded_at
FROM Consumer AS c
JOIN WaterMeter AS wm ON wm.consumer_id = c.consumer_id
LEFT JOIN MeterReading AS mr ON mr.water_meter_id = wm.water_meter_id
    AND mr.recorded_at = (
        SELECT MAX(mr2.recorded_at)
        FROM MeterReading AS mr2
        WHERE mr2.water_meter_id = wm.water_meter_id
    );

-- Show the total volume supplied to each zone.
USE water_monitoring;

CREATE OR REPLACE VIEW vw_zone_supply_summary AS
SELECT
    z.zone_id,
    z.zone_name,
    COUNT(zs.zone_supply_id) AS supply_record_count,
    IFNULL(SUM(zs.volume_supplied), 0) AS total_volume_supplied
FROM DistributionZone AS z
LEFT JOIN ZoneSupply AS zs ON zs.zone_id = z.zone_id
GROUP BY z.zone_id, z.zone_name;

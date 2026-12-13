-- Return supply totals for an optional zone and date range.
USE water_monitoring;

DROP PROCEDURE IF EXISTS sp_report_zone_supply;
DELIMITER $$
CREATE PROCEDURE sp_report_zone_supply(
    IN p_zone_id INT UNSIGNED,
    IN p_from_time DATETIME,
    IN p_to_time DATETIME
)
BEGIN
    -- Join zone supply records and calculate totals for the report button.
    SELECT
        z.zone_id,
        z.zone_name,
        COUNT(zs.zone_supply_id) AS supply_record_count,
        IFNULL(SUM(zs.volume_supplied), 0) AS total_volume_supplied
    FROM DistributionZone AS z
    LEFT JOIN ZoneSupply AS zs ON zs.zone_id = z.zone_id
        AND (p_from_time IS NULL OR zs.period_start >= p_from_time)
        AND (p_to_time IS NULL OR zs.period_end <= p_to_time)
    WHERE p_zone_id IS NULL OR z.zone_id = p_zone_id
    GROUP BY z.zone_id, z.zone_name
    ORDER BY z.zone_name;
END$$
DELIMITER ;

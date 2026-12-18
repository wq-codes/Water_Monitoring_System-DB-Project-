import type { Page, Row, User } from './types'

export const demoUser: User = { user_id: 1, username: 'Alex Morgan', email: 'alex@example.com', role_name: 'Administrator', account_status: 'Active', consumer_id: null, created_at: '2026-12-01T00:00:00' }

const zones = ['North District', 'South District']

export const demoRows: Record<string, Row[]> = {
  zones: [
    { zone_id: 1, zone_name: zones[0], zone_type: 'Residential', operator_user_id: 2, location_description: 'Northern service area' },
    { zone_id: 2, zone_name: zones[1], zone_type: 'Commercial', operator_user_id: 2, location_description: 'Southern service area' },
  ],
  'water-sources': [
    { water_source_id: 1, source_name: 'North River Intake', source_type: 'River', location_description: 'North riverbank' },
    { water_source_id: 2, source_name: 'East Borefield', source_type: 'Groundwater', location_description: 'East service area' },
  ],
  'treatment-plants': [
    { treatment_plant_id: 1, plant_name: 'Central Treatment Plant', location_description: 'Industrial Road' },
    { treatment_plant_id: 2, plant_name: 'East Treatment Plant', location_description: 'Borefield Road' },
  ],
  'source-plant-links': [
    { water_source_id: 1, treatment_plant_id: 1, connected_on: '2026-01-10' },
    { water_source_id: 2, treatment_plant_id: 2, connected_on: '2026-03-12' },
  ],
  reservoirs: [
    { reservoir_id: 1, treatment_plant_id: 1, reservoir_name: 'North Reservoir', capacity_volume: '25000.00' },
    { reservoir_id: 2, treatment_plant_id: 2, reservoir_name: 'South Reservoir', capacity_volume: '18500.00' },
  ],
  'reservoir-zone-links': [
    { reservoir_id: 1, zone_id: 1 },
    { reservoir_id: 2, zone_id: 2 },
  ],
  pipes: [
    { pipe_segment_id: 1, zone_id: 1, pipe_code: 'DEMO-N-001', material: 'Ductile iron', length_m: '420.00', installed_on: '2020-04-15' },
    { pipe_segment_id: 2, zone_id: 2, pipe_code: 'DEMO-S-001', material: 'HDPE', length_m: '310.00', installed_on: '2023-02-11' },
  ],
  stations: [
    { station_id: 1, station_name: 'North Monitoring Station', zone_id: 1, location_description: 'Northern service inlet' },
    { station_id: 2, station_name: 'South Monitoring Station', zone_id: 2, location_description: 'Southern service inlet' },
  ],
  'measurement-types': [
    { measurement_type_id: 1, measurement_name: 'pH', unit_name: 'pH' },
    { measurement_type_id: 2, measurement_name: 'Turbidity', unit_name: 'NTU' },
  ],
  sensors: [
    { sensor_id: 1, station_id: 1, measurement_type_id: 1, serial_number: 'DEMO-SN-PH-01', sensor_status: 'Active', installed_on: '2025-06-01' },
    { sensor_id: 2, station_id: 2, measurement_type_id: 2, serial_number: 'DEMO-SN-TU-02', sensor_status: 'Active', installed_on: '2025-06-02' },
  ],
  'sensor-readings': [
    { sensor_reading_id: 1, sensor_id: 1, reading_value: '7.2000', recorded_at: '2026-12-17T08:00:00' },
    { sensor_reading_id: 2, sensor_id: 2, reading_value: '4.8000', recorded_at: '2026-12-17T08:10:00' },
  ],
  'water-samples': [
    { water_sample_id: 1, station_id: 1, collected_by_user_id: 2, sample_code: 'DEMO-WS-001', collected_at: '2026-12-17T06:00:00' },
    { water_sample_id: 2, station_id: 2, collected_by_user_id: 2, sample_code: 'DEMO-WS-002', collected_at: '2026-12-17T07:00:00' },
  ],
  'sample-results': [
    { sample_result_id: 1, water_sample_id: 1, measurement_type_id: 1, result_value: '7.2000', tested_at: '2026-12-17T09:00:00' },
    { sample_result_id: 2, water_sample_id: 2, measurement_type_id: 2, result_value: '4.8000', tested_at: '2026-12-17T10:00:00' },
  ],
  alerts: [
    { alert_id: 1, alert_message: 'North station pH reading needs review', severity: 'Medium', alert_status: 'Open', station_id: 1, station_name: 'North Monitoring Station', sensor_reading_id: 1, sample_result_id: null, created_at: '2026-12-17T08:05:00', resolved_at: null },
    { alert_id: 2, alert_message: 'High turbidity found in south sample', severity: 'Critical', alert_status: 'In Progress', station_id: 2, station_name: 'South Monitoring Station', sensor_reading_id: null, sample_result_id: 2, created_at: '2026-12-17T10:05:00', resolved_at: null },
  ],
  'work-orders': [
    { work_order_id: 1, alert_id: 1, work_order_title: 'Inspect north station reading', work_order_details: 'Review the pH sensor and confirm its calibration.', work_order_status: 'In Progress', assigned_user_id: null, assigned_username: null, opened_at: '2026-12-17T08:30:00', closed_at: null },
    { work_order_id: 2, alert_id: 2, work_order_title: 'Collect a south station follow-up sample', work_order_details: 'Repeat turbidity testing and inspect the station.', work_order_status: 'Open', assigned_user_id: null, assigned_username: null, opened_at: '2026-12-17T10:30:00', closed_at: null },
  ],
  'zone-supplies': [
    { zone_supply_id: 1, zone_id: 1, reservoir_id: 1, recorded_by_user_id: 2, period_start: '2026-12-01T00:00:00', period_end: '2026-12-17T00:00:00', volume_supplied: '12500.00' },
    { zone_supply_id: 2, zone_id: 2, reservoir_id: 2, recorded_by_user_id: 2, period_start: '2026-12-01T00:00:00', period_end: '2026-12-17T00:00:00', volume_supplied: '9800.00' },
  ],
  consumers: [
    { consumer_id: 1, user_id: 3, consumer_name: 'Taylor Reed', email: 'taylor@example.com', phone: '+92 300 1110001', service_address: '24 Garden Avenue, North District' },
    { consumer_id: 2, user_id: null, consumer_name: 'Amina Shah', email: 'amina@example.com', phone: '+92 300 1110002', service_address: '18 Canal Road, South District' },
  ],
  'water-meters': [
    { water_meter_id: 1, consumer_id: 1, meter_number: 'DEMO-WM-0001', installed_on: '2025-01-15', meter_status: 'Active' },
    { water_meter_id: 2, consumer_id: 2, meter_number: 'DEMO-WM-0002', installed_on: '2025-01-16', meter_status: 'Active' },
  ],
  'meter-readings': [
    { meter_reading_id: 1, water_meter_id: 1, reading_value: '1000.000', recorded_at: '2026-11-01T00:00:00' },
    { meter_reading_id: 2, water_meter_id: 1, reading_value: '1032.500', recorded_at: '2026-12-01T00:00:00' },
  ],
  bills: [
    { bill_id: 1, consumer_id: 1, water_meter_id: 1, period_start: '2026-11-01T00:00:00', period_end: '2026-11-15T00:00:00', opening_reading: '1000.000', closing_reading: '1000.000', usage_units: '0.000', rate_per_unit: '42.5000', amount_due: '0.00', currency_code: 'PKR', generated_at: '2026-12-17T11:00:00' },
    { bill_id: 2, consumer_id: 1, water_meter_id: 1, period_start: '2026-11-15T00:00:00', period_end: '2026-12-01T00:00:00', opening_reading: '1000.000', closing_reading: '1032.500', usage_units: '32.500', rate_per_unit: '42.5000', amount_due: '1381.25', currency_code: 'PKR', generated_at: '2026-12-17T11:05:00' },
  ],
  users: [
    { user_id: 1, username: 'Alex Morgan', email: 'alex@example.com', role_id: 1, account_status: 'Active', created_at: '2026-12-01T00:00:00' },
    { user_id: 2, username: 'Jordan Lee', email: 'jordan@example.com', role_id: 2, account_status: 'Active', created_at: '2026-12-02T00:00:00' },
    { user_id: 3, username: 'Taylor Reed', email: 'taylor@example.com', role_id: 4, account_status: 'Active', created_at: '2026-12-03T00:00:00' },
  ],
  roles: ['Administrator', 'Operator', 'Technician', 'Consumer'].map((name, i) => ({ role_id: i + 1, role_name: name, role_description: ['Manage the system and team.', 'Monitor and record water supply.', 'Complete assigned maintenance.', 'View personal usage and bills.'][i] })),
}

export const demoSupply = demoRows['zone-supplies'].map((row, i) => ({ zone_id: i + 1, zone_name: zones[i], supply_record_count: 1, total_volume_supplied: row.volume_supplied }))

export function demoPage(slug: string, limit = 10, offset = 0): Page {
  const rows = demoRows[slug] || []
  return { data: rows.slice(offset, offset + limit), limit, offset, has_more: rows.length > offset + limit }
}

function localDateKey(value: Date) {
  return `${value.getFullYear()}-${String(value.getMonth() + 1).padStart(2, '0')}-${String(value.getDate()).padStart(2, '0')}`
}

function localDate(value: unknown) {
  return new Date(String(value).replace(' ', 'T'))
}

export function getDemoDashboard() {
  const now = new Date()
  const today = new Date(now)
  today.setHours(0, 0, 0, 0)
  const nextDay = new Date(today)
  nextDay.setDate(nextDay.getDate() + 1)
  const startOfLastSevenDays = new Date(today)
  startOfLastSevenDays.setDate(startOfLastSevenDays.getDate() - 6)
  const startOfLastFourteenDays = new Date(today)
  startOfLastFourteenDays.setDate(startOfLastFourteenDays.getDate() - 13)
  const startOfPreviousSevenDays = new Date(today)
  startOfPreviousSevenDays.setDate(startOfPreviousSevenDays.getDate() - 13)
  const readings = demoRows['sensor-readings']
  const activityByDay = new Map<string, number>()
  for (let day = new Date(startOfLastFourteenDays); day < nextDay; day.setDate(day.getDate() + 1)) activityByDay.set(localDateKey(day), 0)
  for (const reading of readings) {
    const recordedAt = localDate(reading.recorded_at)
    const key = localDateKey(recordedAt)
    if (activityByDay.has(key)) activityByDay.set(key, (activityByDay.get(key) || 0) + 1)
  }
  const weekStart = (value: Date) => {
    const date = new Date(value)
    date.setHours(0, 0, 0, 0)
    date.setDate(date.getDate() - ((date.getDay() + 6) % 7))
    return date
  }
  const supplyWeeks = new Map<string, { week_start: string; supply_record_count: number; total_volume_supplied: number }>()
  for (const supply of demoRows['zone-supplies']) {
    const start = weekStart(localDate(supply.period_end))
    const key = localDateKey(start)
    const entry = supplyWeeks.get(key) || { week_start: key, supply_record_count: 0, total_volume_supplied: 0 }
    entry.supply_record_count += 1
    entry.total_volume_supplied += Number(supply.volume_supplied)
    supplyWeeks.set(key, entry)
  }
  const currentSupplyStart = new Date(startOfLastSevenDays)
  const previousSupplyStart = new Date(startOfPreviousSevenDays)
  const supplyInWindow = (start: Date, end: Date) => demoRows['zone-supplies'].filter(row => {
    const periodEnd = localDate(row.period_end)
    return periodEnd >= start && periodEnd < end
  })
  const recentSupply = supplyInWindow(currentSupplyStart, nextDay)
  const previousSupply = supplyInWindow(previousSupplyStart, currentSupplyStart)
  const unresolved = demoRows.alerts.filter(row => row.alert_status !== 'Resolved')
  const severityCounts = new Map<string, number>()
  unresolved.forEach(row => severityCounts.set(String(row.severity), (severityCounts.get(String(row.severity)) || 0) + 1))
  const sensorStatuses = demoRows.sensors.reduce<Record<string, number>>((totals, row) => {
    const status = String(row.sensor_status)
    totals[status] = (totals[status] || 0) + 1
    return totals
  }, {})
  const latest = (rows: Row[], field: string): string | null => rows.map(row => row[field]).filter(value => value != null).map(String).sort((a, b) => localDate(b).getTime() - localDate(a).getTime())[0] || null
  return {
    supply: demoSupply,
    alerts: unresolved,
    work_orders: demoRows['work-orders'],
    snapshot_at: now.toISOString(),
    counts: {
      zones: demoRows.zones.length,
      assigned_operator_zones: demoRows.zones.filter(row => row.operator_user_id != null).length,
      sources: demoRows['water-sources'].length,
      connected_sources: new Set(demoRows['source-plant-links'].map(row => row.water_source_id)).size,
      total_sensors: demoRows.sensors.length,
      sensors: sensorStatuses.Active || 0,
      inactive_sensors: sensorStatuses.Inactive || 0,
      sensors_needing_repair: sensorStatuses['Needs Repair'] || 0,
      alerts: unresolved.length,
    },
    alert_severity: [...severityCounts].map(([severity, alert_count]) => ({ severity, alert_count })),
    latest_times: {
      latest_sensor_reading_at: latest(readings, 'recorded_at'),
      latest_alert_at: latest(demoRows.alerts, 'created_at'),
      latest_supply_period_end: latest(demoRows['zone-supplies'], 'period_end'),
    },
    sensor_activity: [...activityByDay].map(([activity_day, reading_count]) => ({ activity_day, reading_count })),
    supply_history: [...supplyWeeks.values()].sort((a, b) => a.week_start.localeCompare(b.week_start)),
    supply_activity_comparison: {
      recent_records: recentSupply.length,
      recent_volume: recentSupply.reduce((total, row) => total + Number(row.volume_supplied), 0),
      previous_records: previousSupply.length,
      previous_volume: previousSupply.reduce((total, row) => total + Number(row.volume_supplied), 0),
    },
  }
}

import type { Page, Row, User } from './types'

export const demoUser: User = { user_id: 1, username: 'Alex Morgan', email: 'alex@example.com', role_name: 'Administrator', account_status: 'Active', consumer_id: null, created_at: '2026-12-01T00:00:00' }
const zones = ['North district', 'Central district', 'East gardens', 'South district', 'West park', 'Riverside']
export const demoRows: Record<string, Row[]> = {
  zones: zones.map((name, i) => ({ zone_id: i + 1, zone_name: name, zone_type: i === 1 ? 'Commercial' : 'Residential', operator_user_id: 2, location_description: ['Northern service area', 'City centre', 'East residential area', 'Southern service area', 'West community', 'River-facing district'][i] })),
  'water-sources': [{ water_source_id: 1, source_name: 'River intake', source_type: 'River', location_description: 'North riverbank' }, { water_source_id: 2, source_name: 'East borefield', source_type: 'Groundwater', location_description: 'East gardens' }],
  'treatment-plants': [{ treatment_plant_id: 1, plant_name: 'Central treatment works', location_description: 'Industrial road' }],
  'source-plant-links': [{ water_source_id: 1, treatment_plant_id: 1, connected_on: '2026-01-10' }],
  reservoirs: [{ reservoir_id: 1, treatment_plant_id: 1, reservoir_name: 'North reservoir', capacity_volume: '25000.00' }, { reservoir_id: 2, treatment_plant_id: 1, reservoir_name: 'Hilltop storage', capacity_volume: '18500.00' }],
  'reservoir-zone-links': zones.map((_, i) => ({ reservoir_id: i < 3 ? 1 : 2, zone_id: i + 1 })),
  pipes: [{ pipe_segment_id: 1, zone_id: 1, pipe_code: 'PL-N-001', material: 'Ductile iron', length_m: '420.00', installed_on: '2026-02-14' }],
  stations: zones.map((name, i) => ({ station_id: i + 1, station_name: name + ' station', zone_id: i + 1, location_description: 'Distribution inlet' })),
  'measurement-types': [{ measurement_type_id: 1, measurement_name: 'pH', unit_name: 'pH' }, { measurement_type_id: 2, measurement_name: 'Turbidity', unit_name: 'NTU' }, { measurement_type_id: 3, measurement_name: 'Pressure', unit_name: 'bar' }],
  sensors: Array.from({ length: 12 }, (_, i) => ({ sensor_id: i + 1, station_id: i % 6 + 1, measurement_type_id: i % 3 + 1, serial_number: `SN-${String(i + 1).padStart(4, '0')}`, sensor_status: 'Active', installed_on: '2026-02-20' })),
  'sensor-readings': Array.from({ length: 12 }, (_, i) => ({ sensor_reading_id: i + 1, sensor_id: i + 1, reading_value: [7.2, 0.8, 3.6][i % 3].toFixed(4), recorded_at: '2026-12-15T08:30:00' })),
  'water-samples': [{ water_sample_id: 1, station_id: 1, collected_by_user_id: 2, sample_code: 'WS-1215-01', collected_at: '2026-12-15T06:00:00' }],
  'sample-results': [{ sample_result_id: 1, water_sample_id: 1, measurement_type_id: 1, result_value: '7.2000', tested_at: '2026-12-15T08:00:00' }],
  alerts: [
    { alert_id: 1, alert_message: 'Pressure drop at the north inlet', severity: 'High', alert_status: 'Open', station_id: 1, station_name: 'North district station', sensor_reading_id: 3, sample_result_id: null, created_at: '2026-12-15T08:45:00', resolved_at: null },
    { alert_id: 2, alert_message: 'Turbidity reading needs review', severity: 'Medium', alert_status: 'In Progress', station_id: 3, station_name: 'East gardens station', sensor_reading_id: 2, sample_result_id: null, created_at: '2026-12-15T07:20:00', resolved_at: null },
    { alert_id: 3, alert_message: 'Check the riverside sensor reading', severity: 'Low', alert_status: 'Open', station_id: 6, station_name: 'Riverside station', sensor_reading_id: 6, sample_result_id: null, created_at: '2026-12-14T15:10:00', resolved_at: null },
  ],
  'work-orders': [
    { work_order_id: 1, alert_id: 1, work_order_title: 'Inspect north inlet valve', work_order_details: 'Check pressure and valve position.', work_order_status: 'In Progress', assigned_user_id: 3, assigned_username: 'Sam Wilson', opened_at: '2026-12-15T09:00:00', closed_at: null },
    { work_order_id: 2, alert_id: 2, work_order_title: 'Calibrate turbidity sensor', work_order_details: 'Review the latest samples before calibration.', work_order_status: 'Open', assigned_user_id: 3, assigned_username: 'Sam Wilson', opened_at: '2026-12-15T08:00:00', closed_at: null },
  ],
  'zone-supplies': zones.map((_, i) => ({ zone_supply_id: i + 1, zone_id: i + 1, reservoir_id: i < 3 ? 1 : 2, recorded_by_user_id: 2, period_start: '2026-12-01T00:00:00', period_end: '2026-12-15T00:00:00', volume_supplied: [12480, 18200, 10300, 21750, 15400, 13650][i].toFixed(2) })),
  consumers: [{ consumer_id: 1, user_id: 4, consumer_name: 'Taylor Reed', email: 'taylor@example.com', phone: '+92 300 0000000', service_address: '24 Garden Avenue, North district' }],
  'water-meters': [{ water_meter_id: 1, consumer_id: 1, meter_number: 'WM-0001', installed_on: '2026-01-15', meter_status: 'Active' }],
  'meter-readings': [{ meter_reading_id: 1, water_meter_id: 1, reading_value: '124.000', recorded_at: '2026-11-01T00:00:00' }, { meter_reading_id: 2, water_meter_id: 1, reading_value: '151.000', recorded_at: '2026-12-01T00:00:00' }],
  bills: [{ bill_id: 1, consumer_id: 1, water_meter_id: 1, period_start: '2026-11-01T00:00:00', period_end: '2026-12-01T00:00:00', opening_reading: '124.000', closing_reading: '151.000', usage_units: '27.000', rate_per_unit: '45.0000', amount_due: '1215.00', currency_code: 'PKR', generated_at: '2026-12-01T08:00:00' }],
  users: [{ user_id: 1, username: 'Alex Morgan', email: 'alex@example.com', role_id: 1, account_status: 'Active', created_at: '2026-01-01T00:00:00' }, { user_id: 2, username: 'Jordan Lee', email: 'jordan@example.com', role_id: 2, account_status: 'Active', created_at: '2026-01-02T00:00:00' }, { user_id: 3, username: 'Sam Wilson', email: 'sam@example.com', role_id: 3, account_status: 'Active', created_at: '2026-01-02T00:00:00' }],
  roles: ['Administrator', 'Operator', 'Technician', 'Consumer'].map((name, i) => ({ role_id: i + 1, role_name: name, role_description: ['Manage the system and team.', 'Monitor and record water supply.', 'Complete assigned maintenance.', 'View personal usage and bills.'][i] })),
}
export const demoSupply = demoRows['zone-supplies'].map((row, i) => ({ zone_id: i + 1, zone_name: zones[i], supply_record_count: 1, total_volume_supplied: row.volume_supplied }))
export function demoPage(slug: string, limit = 10, offset = 0): Page {
  const rows = demoRows[slug] || []
  return { data: rows.slice(offset, offset + limit), limit, offset, has_more: rows.length > offset + limit }
}
export const demoDashboard = { counts: { zones: 6, sources: 2, sensors: 12, alerts: 3 }, supply: demoSupply, alerts: demoRows.alerts, work_orders: demoRows['work-orders'] }

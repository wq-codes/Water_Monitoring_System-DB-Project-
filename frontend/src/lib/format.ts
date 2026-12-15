import type { Field, Row } from './types'

const names: Record<string, string> = {
  water_source_id: 'Source', treatment_plant_id: 'Plant', reservoir_id: 'Reservoir', zone_id: 'Zone',
  station_id: 'Station', measurement_type_id: 'Measurement', sensor_id: 'Sensor', user_id: 'User',
  operator_user_id: 'Operator', collected_by_user_id: 'Collected by', recorded_by_user_id: 'Recorded by',
  assigned_user_id: 'Assigned to', sample_result_id: 'Test result', water_sample_id: 'Sample',
  water_meter_id: 'Meter', consumer_id: 'Consumer', sensor_reading_id: 'Reading', role_id: 'Role',
  work_order_title: 'Work order', work_order_status: 'Status', alert_status: 'Status', account_status: 'Status',
  meter_status: 'Status', sensor_status: 'Status', capacity_volume: 'Capacity', volume_supplied: 'Volume supplied',
  reading_value: 'Reading', result_value: 'Result', amount_due: 'Amount due', rate_per_unit: 'Rate / unit',
  location_description: 'Location', service_address: 'Service address', length_m: 'Length (m)',
}
export const label = (key: string) => names[key] || key.replaceAll('_', ' ').replace(/^./, c => c.toUpperCase())
export function formatValue(value: Row[string], key = '') {
  if (value === null || value === undefined || value === '') return '—'
  if (/(?:_at|_start|_end)$/.test(key) && typeof value === 'string') {
    const time = new Date(/Z$|[+-]\d\d:\d\d$/.test(value) ? value : value + 'Z')
    if (!Number.isNaN(time.getTime())) return time.toLocaleString(undefined, { month: 'short', day: 'numeric', year: 'numeric', hour: '2-digit', minute: '2-digit' })
  }
  if (key.endsWith('_id')) return `#${value}`
  return String(value)
}
export function serializeForm(fields: Field[], values: Record<string, string>) {
  return Object.fromEntries(fields.map(field => {
    const value = values[field.name] ?? ''
    if (!value) return [field.name, null]
    if (field.type === 'number') return [field.name, Number(value)]
    if (field.type === 'datetime-local') return [field.name, new Date(value).toISOString().replace('.000Z', 'Z')]
    return [field.name, field.type === 'password' ? value : value.trim()]
  }))
}
export function csv(rows: Row[], columns: string[]) {
  const escape = (value: unknown) => {
    let text = String(value ?? '')
    if (/^[=+\-@\t\r]/.test(text)) text = `'${text}`
    return '"' + text.replaceAll('"', '""') + '"'
  }
  return [columns.map(label), ...rows.map(row => columns.map(key => row[key]))].map(row => row.map(escape).join(',')).join('\r\n')
}

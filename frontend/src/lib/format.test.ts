import { describe, expect, it } from 'vitest'
import { csv, formatValue, serializeForm } from './format'
import type { Field } from './types'

describe('database form serialization', () => {
  it('preserves decimal precision without converting quantities to floats', () => {
    const fields: Field[] = [{ name: 'reading_value', label: 'Reading', type: 'decimal' }]
    expect(serializeForm(fields, { reading_value: ' 9999999999.1234 ' })).toEqual({ reading_value: '9999999999.1234' })
  })

  it('preserves intentional password whitespace while trimming ordinary text', () => {
    const fields: Field[] = [{ name: 'password', label: 'Password', type: 'password' }, { name: 'username', label: 'Username' }]
    expect(serializeForm(fields, { password: ' a private password ', username: ' person ' })).toEqual({ password: ' a private password ', username: 'person' })
  })

  it('sends absent optional foreign keys as null and selected keys as integers', () => {
    const fields: Field[] = [{ name: 'station_id', label: 'Station', type: 'number' }, { name: 'sensor_reading_id', label: 'Reading', type: 'number' }]
    expect(serializeForm(fields, { station_id: '7', sensor_reading_id: '' })).toEqual({ station_id: 7, sensor_reading_id: null })
  })

  it('converts local input into UTC at whole-second precision', () => {
    const local = '2026-12-15T19:29:07'
    const result = serializeForm([{ name: 'recorded_at', label: 'Time', type: 'datetime-local' }], { recorded_at: local })
    expect(result.recorded_at).toBe(new Date(local).toISOString().replace('.000Z', 'Z'))
    expect(String(result.recorded_at)).toMatch(/:\d{2}Z$/)
  })

  it('leaves installation dates as calendar dates', () => {
    expect(serializeForm([{ name: 'installed_on', label: 'Date', type: 'date' }], { installed_on: '2026-12-15' })).toEqual({ installed_on: '2026-12-15' })
  })
})

describe('record exports and display', () => {
  it('escapes embedded CSV quotes and preserves multiline values', () => {
    expect(csv([{ name: 'Pipe "A", north\nsector' }], ['name'])).toBe('"Name"\r\n"Pipe ""A"", north\nsector"')
  })

  it.each(['=HYPERLINK("https://example.com")', '+SUM(1,2)', '-2+3', '@SUM(1,2)', '\t=1', '\r=1'])('neutralizes spreadsheet formulas: %s', value => {
    expect(csv([{ name: value }], ['name'])).toContain('"\'' + value.replaceAll('"', '""'))
  })

  it('keeps bill amounts exact and displays missing values distinctly from zero', () => {
    expect(formatValue('62.50', 'amount_due')).toBe('62.50')
    expect(formatValue(0)).toBe('0')
    expect(formatValue(null)).toBe('—')
  })
})

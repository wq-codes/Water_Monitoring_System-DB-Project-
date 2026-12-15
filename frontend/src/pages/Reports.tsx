import { useEffect, useState } from 'react'
import { useSearchParams } from 'react-router-dom'
import { Download, FileChartColumn, SlidersHorizontal } from 'lucide-react'
import { useWorkspace } from '../components/WorkspaceContext'
import { reports } from '../lib/resources'
import { api, errorMessage } from '../lib/api'
import { csv, serializeForm } from '../lib/format'
import { demoRows, demoSupply } from '../lib/demo'
import type { Field, Page, Row } from '../lib/types'
import { FieldControl } from '../components/Fields'
import { DataTable, downloadCsv, Pagination } from '../components/DataTable'
import { Empty, ErrorState, Loading } from '../components/States'

export default function Reports() {
  const { user, demo } = useWorkspace()
  const [params, setParams] = useSearchParams()
  const available = reports.filter(report => report.roles.includes(user.role_name))
  const selected = available.find(report => report.slug === params.get('report')) || available[0]
  const [values, setValues] = useState<Record<string, string>>({})
  const [applied, setApplied] = useState<Record<string, string>>({})
  const [offset, setOffset] = useState(0)
  const [page, setPage] = useState<Page | null>(null)
  const [busy, setBusy] = useState(true)
  const [error, setError] = useState('')
  const [version, setVersion] = useState(0)
  const dateFields: Field[] = [{ name: 'from_time', label: 'From', type: 'datetime-local' }, { name: 'to_time', label: 'To', type: 'datetime-local' }]
  const fields = [...selected.fields.filter(field => !(user.role_name === 'Consumer' && field.name === 'consumer_id')), ...dateFields]
  useEffect(() => { setValues({}); setApplied({}); setOffset(0) }, [selected.slug])
  useEffect(() => {
    const controller = new AbortController()
    document.title = 'Reports · Waterline'; setBusy(true); setError('')
    const query = new URLSearchParams({ ...applied, limit: '20', offset: String(offset) })
    let request: Promise<Page>
    if (demo) {
      const mapping: Record<string, Row[]> = { 'zone-supply': demoSupply, 'consumer-bills': demoRows.bills, 'consumer-usage': demoRows['meter-readings'], 'open-work-orders': demoRows['work-orders'] }
      let rows = mapping[selected.slug] || demoRows[selected.slug] || []
      rows = rows.filter(row => Object.entries(applied).every(([key,value]) => key.endsWith('_time') || String(row[key]) === value))
      request = Promise.resolve({ data: rows.slice(offset, offset + 20), has_more: rows.length > offset + 20, limit: 20, offset })
    } else request = api<Page>(`/reports/${selected.slug}?${query}`, { signal: controller.signal })
    request.then(setPage).catch(error => { if (error.name !== 'AbortError') setError(errorMessage(error)) }).finally(() => { if (!controller.signal.aborted) setBusy(false) })
    return () => controller.abort()
  }, [selected.slug, offset, applied, demo, version])
  function apply(event: React.FormEvent) {
    event.preventDefault()
    if (values.from_time && values.to_time && values.from_time > values.to_time) { setError('The end date must be after the start date.'); return }
    const data = serializeForm(fields, values)
    setOffset(0); setApplied(Object.fromEntries(Object.entries(data).filter(([, value]) => value != null).map(([key, value]) => [key, String(value)])))
  }
  const columns = page?.data[0] ? Object.keys(page.data[0]) : []
  return <><div className="page-heading"><div><span className="page-eyebrow">A clearer perspective</span><h1>Reports</h1><p>Turn your network records into a view you can work with.</p></div><FileChartColumn className="heading-icon" size={30} strokeWidth={1.3}/></div><div className="report-tabs" role="tablist" aria-label="Report type">{available.map(report => <button role="tab" aria-selected={report.slug === selected.slug} className={report.slug === selected.slug ? 'active' : ''} key={report.slug} onClick={() => setParams({report: report.slug})}>{report.title}</button>)}</div><section className="panel report-panel"><div className="panel-heading"><div><h2>{selected.title}</h2><p>{user.role_name === 'Consumer' ? 'Results are limited to your own account.' : 'Choose a time range and the records you want to see.'}</p></div><SlidersHorizontal size={18}/></div>{!demo ? <form onSubmit={apply} className="report-filters">{fields.map(field => <FieldControl key={selected.slug + field.name} field={field} value={values[field.name] || ''} onChange={value => setValues(current => ({...current, [field.name]: value}))}/>)}<div className="report-filter-actions"><button className="button button-primary button-small" disabled={busy}>Apply filters</button><button type="button" className="text-button" onClick={() => { setValues({}); setApplied({}); setOffset(0) }}>Reset</button></div></form> : <div className="report-demo-hint">Example report. Sign in to filter your own database records.</div>}<div className="report-result-heading"><span>{busy ? 'Preparing report…' : `${page?.data.length || 0} results on this page`}</span><button className="button button-outline button-small" disabled={!page?.data.length || busy} onClick={() => downloadCsv(csv(page!.data, columns), `waterline-${selected.slug}.csv`)}><Download size={15}/>Export page</button></div>{error ? <ErrorState message={error} retry={() => setVersion(version + 1)}/> : busy ? <Loading label="Preparing your report…"/> : page?.data.length ? <DataTable rows={page.data} columns={columns}/> : <Empty title="No records in this view" body="Try a wider date range or clear the filters."/>}<Pagination offset={offset} limit={20} count={page?.data.length || 0} hasMore={page?.has_more || false} onPage={setOffset} loading={busy}/></section><p className="table-help">Times are displayed in your local timezone. Decimal values preserve the precision recorded in the database.</p></>
}

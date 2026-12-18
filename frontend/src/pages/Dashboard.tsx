import { forwardRef, useEffect, useLayoutEffect, useRef, useState } from 'react'
import { Link } from 'react-router-dom'
import { Activity, ArrowDownRight, ArrowUpRight, CircleCheck, Droplets, Gauge, MapPin, MoreHorizontal, Plus, Radio, TriangleAlert, Waves, Wrench } from 'lucide-react'
import { Area, AreaChart, Bar, BarChart, CartesianGrid, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts'
import gsap from 'gsap'
import { MotionPathPlugin } from 'gsap/MotionPathPlugin'
import { useWorkspace } from '../components/WorkspaceContext'
import { api, errorMessage } from '../lib/api'
import { getDemoDashboard } from '../lib/demo'
import type { Row } from '../lib/types'
import { Loading, ErrorState, Empty } from '../components/States'
import { Status } from '../components/Status'
import { formatValue } from '../lib/format'
import '../overview.css'

gsap.registerPlugin(MotionPathPlugin)

interface Overview {
  counts: Record<string, number>
  supply?: Row[]
  alerts?: Row[]
  work_orders?: Row[]
  recent_bills?: Row[]
  meters?: Row[]
  snapshot_at?: string | null
  alert_severity?: { severity: string; alert_count: number }[]
  latest_times?: { latest_sensor_reading_at: string | null; latest_alert_at: string | null; latest_supply_period_end: string | null }
  sensor_activity?: { activity_day: string; reading_count: number }[]
  supply_history?: { week_start: string; supply_record_count: number; total_volume_supplied: number }[]
  supply_activity_comparison?: { recent_records: number; recent_volume: number; previous_records: number; previous_volume: number }
}

export default function Dashboard() {
  const { demo, user, base } = useWorkspace()
  const [data, setData] = useState<Overview | null>(null)
  const [error, setError] = useState('')
  const [version, setVersion] = useState(0)
  const [reducedMotion, setReducedMotion] = useState(() => window.matchMedia('(prefers-reduced-motion: reduce)').matches)
  const [now, setNow] = useState(() => Date.now())
  const [supplyView, setSupplyView] = useState<'zones' | 'weeks'>('zones')
  const dashboard = useRef<HTMLDivElement>(null)
  const connectedNetwork = useRef<HTMLDivElement>(null)
  useEffect(() => {
    document.title = 'Overview · Waterline'
    if (demo) { setData(getDemoDashboard()); return }
    const controller = new AbortController()
    setError('')
    api<{ data: Overview }>('/dashboard', { signal: controller.signal }).then(response => setData({ ...response.data, snapshot_at: new Date().toISOString() })).catch(error => { if (error.name !== 'AbortError') setError(errorMessage(error)) })
    return () => controller.abort()
  }, [demo, version])
  useEffect(() => {
    const interval = window.setInterval(() => setNow(Date.now()), 30_000)
    return () => window.clearInterval(interval)
  }, [])
  useEffect(() => {
    const preference = window.matchMedia('(prefers-reduced-motion: reduce)')
    const update = () => setReducedMotion(preference.matches)
    preference.addEventListener('change', update)
    return () => preference.removeEventListener('change', update)
  }, [])
  useLayoutEffect(() => {
    if (!data || reducedMotion || !dashboard.current) return
    const context = gsap.context(() => {
      gsap.fromTo('.metric-card, .dashboard-grid > .panel', { autoAlpha: 0, y: 14 }, {
        autoAlpha: 1, y: 0, duration: 0.62, ease: 'power2.out', stagger: 0.085,
        clearProps: 'opacity,visibility,transform',
      })
    }, dashboard)
    return () => context.revert()
  }, [Boolean(data), reducedMotion])
  useEffect(() => {
    const root = connectedNetwork.current
    if (!root || reducedMotion) return
    const context = gsap.context(() => {
      const timeline = gsap.timeline({ repeat: -1 })
      timeline.to('.network-flow-line', { strokeDashoffset: -20, duration: 3.7, ease: 'none', stagger: 0.02 }, 0)
      gsap.utils.toArray<SVGElement>('.network-node').forEach((node, index) => {
        timeline.fromTo(node, { scale: 1 }, {
          scale: 1.1, filter: 'drop-shadow(0 0 7px #35a5dc66)', duration: 0.32, yoyo: true, repeat: 1,
          ease: 'sine.inOut', transformOrigin: 'center',
        }, index * 0.62)
      })
      root.querySelectorAll<SVGCircleElement>('.community-ripple').forEach((ripple, index) => {
        timeline.fromTo(ripple, { scale: 0.55, autoAlpha: 0.55 }, {
          scale: 1.5, autoAlpha: 0, duration: 0.82, ease: 'power1.out', transformOrigin: 'center',
        }, 1.98 + index * 0.62)
      })
      root.querySelectorAll<SVGCircleElement>('.network-particle').forEach((particle, index) => {
        const guide = root.querySelector<SVGPathElement>(particle.dataset.guide || '')
        if (guide) gsap.to(particle, {
          duration: 3.8, repeat: -1, delay: index * 0.55, ease: 'none',
          motionPath: { path: guide },
        })
      })
    }, root)
    return () => context.revert()
  }, [Boolean(data), reducedMotion])
  const consumer = user.role_name === 'Consumer'
  const metrics = consumer ? [
    { key: 'meters', title: 'Your water meters', icon: Gauge, caption: 'Connected to your account', path: 'water-meters' },
    { key: 'readings', title: 'Meter readings', icon: Activity, caption: 'Your usage, recorded', path: 'meter-readings' },
    { key: 'bills', title: 'Generated bills', icon: Droplets, caption: 'Clear and traceable', path: 'bills' },
  ] : [
    { key: 'zones', title: 'Distribution zones', icon: MapPin, caption: 'Areas connected to the network', path: 'zones' },
    { key: 'sensors', title: 'Active sensors', icon: Radio, caption: 'Configured for monitoring', path: 'sensors' },
    { key: 'sources', title: 'Water sources', icon: Waves, caption: 'Where the flow begins', path: 'water-sources' },
    { key: 'alerts', title: 'Unresolved alerts', icon: TriangleAlert, caption: 'Needs review', path: 'alerts' },
  ]
  const alertSeverity = new Map((data?.alert_severity || []).map(row => [row.severity, Number(row.alert_count)]))
  const severityOrder = ['Critical', 'High', 'Medium', 'Low']
  const zoneTotal = Number(data?.counts.zones || 0)
  const assignedZones = Number(data?.counts.assigned_operator_zones || 0)
  const totalSensors = Number(data?.counts.total_sensors ?? data?.counts.sensors ?? 0)
  const inactiveSensors = Number(data?.counts.inactive_sensors || 0)
  const sensorsNeedingRepair = Number(data?.counts.sensors_needing_repair || 0)
  const totalSources = Number(data?.counts.sources || 0)
  const connectedSources = Number(data?.counts.connected_sources || 0)
  const timestamps = data?.latest_times
  const sensorComparison = sensorActivityComparison(data?.sensor_activity || [], now)
  const supplyComparison = data?.supply_activity_comparison
  const supplyTotal = data?.supply?.reduce((total, row) => total + Number(row.total_volume_supplied), 0) ?? 0
  const supplyHistory = (data?.supply_history || []).map(row => ({ ...row, supply_record_count: Number(row.supply_record_count), total_volume_supplied: Number(row.total_volume_supplied) }))
  const snapshot = data?.snapshot_at
  const todayLabel = new Date(now).toLocaleDateString(undefined, { day: 'numeric', month: 'long', year: 'numeric' })

  return <div ref={dashboard} className="dashboard-motion-root">
    <div className="page-heading">
      <div><span className="page-eyebrow">{consumer ? 'Your personal water overview' : 'Your network, at a glance'}</span><h1>{consumer ? 'Your water. A clearer view.' : 'Keep good things flowing.'}</h1><p>{consumer ? 'Track your meters, understand your usage, and review your bills.' : 'A little perspective on your water network today.'}</p></div>
      <div className="heading-actions"><span className="overview-snapshot" title={absoluteTime(snapshot)}><i/>{snapshot ? `Data fetched ${relativeTime(snapshot, now)}` : demo ? 'Example snapshot' : 'Waiting for dashboard data'}</span><span className="today-label">{todayLabel}</span><Link className="button button-primary button-small" to={`${base}/${user.role_name === 'Operator' ? 'zone-supplies' : user.role_name === 'Technician' ? 'work-orders' : consumer ? 'bills' : 'zones'}`}><Plus size={16}/>{user.role_name === 'Operator' ? 'Record supply' : user.role_name === 'Technician' ? 'Your work orders' : consumer ? 'View bills' : 'Manage network'}</Link></div>
    </div>
    {error ? <ErrorState message={error} retry={() => setVersion(version + 1)}/> : !data ? <Loading/> : <>
      {consumer ? <div className="metrics-grid three-metrics">{metrics.map(({ key, title, icon: Icon, caption, path }) => <Link key={key} className="metric-card" to={`${base}/${path}`}><div><span>{title}</span><Icon size={18}/></div><AnimatedNumber value={data.counts[key] ?? null} reducedMotion={reducedMotion}/><p>{caption}<ArrowUpRight size={13}/></p></Link>)}</div> : <div className="metrics-grid staff-metrics">
        <Link className="metric-card metric-card-zones" to={`${base}/zones`}>
          <div className="metric-card-heading"><span>Distribution zones</span><MapPin size={18}/></div>
          <AnimatedNumber value={data.counts.zones ?? null} reducedMotion={reducedMotion}/>
          <div className="metric-card-detail"><span>Operator assignment</span><strong>{assignedZones} / {zoneTotal}</strong></div>
          <div className="coverage-track" role="progressbar" aria-label="Zones with an assigned operator" aria-valuemin={0} aria-valuemax={zoneTotal} aria-valuenow={assignedZones}><span style={{ width: zoneTotal ? `${Math.min(100, assignedZones / zoneTotal * 100)}%` : '0%' }}/></div>
        </Link>
        <Link className="metric-card metric-card-sensors" to={`${base}/sensors`}>
          <div className="metric-card-heading"><span>Active sensors</span><Radio size={18}/></div>
          <AnimatedNumber value={data.counts.sensors ?? null} reducedMotion={reducedMotion}/>
          <div className="metric-card-detail sensor-status-detail"><span>{totalSensors} configured · {inactiveSensors} inactive · {sensorsNeedingRepair} need repair</span></div>
          <div className="sensor-trend-row"><div><Sparkline points={sensorSparkline(data.sensor_activity || [], now)} color="#1587b8" label="Sensor readings over the last seven days"/><small>7-day reading activity</small></div><TrendNote current={sensorComparison?.recent_readings} previous={sensorComparison?.previous_readings} unit="readings"/></div>
          <Timestamp value={timestamps?.latest_sensor_reading_at} label="Last reading" now={now}/>
        </Link>
        <Link className="metric-card metric-card-sources" to={`${base}/water-sources`}>
          <div className="metric-card-heading"><span>Water sources</span><Waves size={18}/></div>
          <AnimatedNumber value={data.counts.sources ?? null} reducedMotion={reducedMotion}/>
          <div className="metric-card-detail"><span>Connected to treatment</span><strong>{connectedSources} / {totalSources}</strong></div>
        </Link>
        {(() => { const alertCount = data.counts.alerts ?? null; const clear = alertCount === 0; return <Link className={`metric-card metric-card-alert ${clear ? 'is-clear' : 'has-alerts'}`} to={`${base}/alerts`}>
          <div className="metric-card-heading"><span>Unresolved alerts</span>{clear ? <CircleCheck size={18}/> : <TriangleAlert size={18}/>}</div>
          <AnimatedNumber value={alertCount} reducedMotion={reducedMotion}/>
          <div className="alert-severity-breakdown" aria-label="Unresolved alert severity breakdown">{clear ? <span className="severity-clear">No unresolved alerts</span> : severityOrder.map(severity => <span key={severity} className={`severity-count severity-${severity.toLowerCase()}`}><i/>{severity} <b>{alertSeverity.get(severity) ?? 0}</b></span>)}</div>
          <Timestamp value={timestamps?.latest_alert_at} label="Most recent alert" now={now}/>
        </Link> })()}
      </div>}
      {consumer ? <div className="dashboard-grid"><section className="panel"><div className="panel-heading"><div><h2>Your latest bills</h2><p>Usage and amounts for recent billing periods.</p></div><Link to={`${base}/bills`} className="panel-link">View all <ArrowUpRight size={14}/></Link></div>{data.recent_bills?.length ? <div className="mini-table-scroll"><table className="data-table"><thead><tr><th>Period end</th><th>Usage</th><th>Amount</th></tr></thead><tbody>{data.recent_bills.map(row => <tr key={row.bill_id}><td>{formatValue(row.period_end, 'period_end')}</td><td>{row.usage_units}</td><td>{row.currency_code} {row.amount_due}</td></tr>)}</tbody></table></div> : <Empty title="No bills yet" body="Bills will appear after readings and a tariff have been recorded."/>}</section><section className="panel"><div className="panel-heading"><div><h2>Your meters</h2><p>The latest reading for each connection.</p></div><Gauge size={20}/></div>{data.meters?.length ? data.meters.map(row => <div className="meter-summary" key={row.water_meter_id}><span>{row.meter_number}</span><strong>{row.reading_value ?? 'No reading'}</strong><small>{formatValue(row.recorded_at, 'recorded_at')}</small></div>) : <Empty title="A connection is on its way" body="Your administrator can connect a water meter to your account."/>}</section></div> : <>
        <div className="dashboard-grid"><section className="panel supply-panel">
          <div className="panel-heading"><div><h2>Water supplied by zone</h2><p>Recorded supply totals and weekly changes.</p></div><div className="supply-heading-actions"><div className="supply-view-toggle" role="group" aria-label="Supply chart view"><button className={supplyView === 'zones' ? 'active' : ''} aria-pressed={supplyView === 'zones'} onClick={() => setSupplyView('zones')}>By zone</button><button className={supplyView === 'weeks' ? 'active' : ''} aria-pressed={supplyView === 'weeks'} onClick={() => setSupplyView('weeks')}>By week</button></div><Link className="subtle-chip" to={`${base}/reports?report=zone-supply`}>Report <ChevronDownIcon/></Link></div></div>
          {data.supply?.length ? <><div className="chart-summary"><div><AnimatedNumber value={supplyTotal} reducedMotion={reducedMotion} maximumFractionDigits={2}/><span>All-time recorded volume</span></div><TrendNote current={supplyComparison?.recent_volume} previous={supplyComparison?.previous_volume} currentRecords={supplyComparison?.recent_records} previousRecords={supplyComparison?.previous_records} unit="volume"/></div>
            <div className="supply-chart">{supplyView === 'zones' ? <ResponsiveContainer width="100%" height="100%"><BarChart data={data.supply.slice(0, 6).map(row => ({...row, total_volume_supplied: Number(row.total_volume_supplied), short_name: String(row.zone_name).replace(' district','')}))} margin={{top: 15, right: 10, left: -15, bottom: 5}}><defs><linearGradient id="supplyBarGradient" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stopColor="#20c7c9"/><stop offset="100%" stopColor="#2584d8"/></linearGradient></defs><CartesianGrid strokeDasharray="3 5" vertical={false} stroke="#e1e9f0"/><XAxis dataKey="short_name" axisLine={false} tickLine={false} tick={{fill:'#61778b',fontSize:11}} interval={0} tickMargin={13}/><YAxis axisLine={false} tickLine={false} tick={{fill:'#71869a',fontSize:11}} tickFormatter={value => value >= 1000 ? `${value / 1000}k` : String(value)}/><Tooltip cursor={{fill:'#f0f7fb'}} contentStyle={{borderRadius:9,border:'1px solid #dbe5ed',fontSize:12,boxShadow:'0 8px 24px #102a431c'}} formatter={value => [Number(value).toLocaleString(), 'Volume supplied']}/><Bar dataKey="total_volume_supplied" fill="url(#supplyBarGradient)" activeBar={{fill:'#20c7c9'}} radius={[5,5,0,0]} maxBarSize={42} isAnimationActive={!reducedMotion} animationBegin={160} animationDuration={1550} animationEasing="ease-out"/></BarChart></ResponsiveContainer> : supplyHistory.length >= 2 ? <ResponsiveContainer width="100%" height="100%"><AreaChart data={supplyHistory} margin={{top: 15, right: 12, left: -15, bottom: 5}}><defs><linearGradient id="supplyHistoryFill" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stopColor="#20c7c9" stopOpacity={0.3}/><stop offset="95%" stopColor="#20c7c9" stopOpacity={0.02}/></linearGradient></defs><CartesianGrid strokeDasharray="3 5" vertical={false} stroke="#e1e9f0"/><XAxis dataKey="week_start" tickFormatter={weekLabel} axisLine={false} tickLine={false} tick={{fill:'#61778b',fontSize:10}} interval="preserveStartEnd" tickMargin={13}/><YAxis axisLine={false} tickLine={false} tick={{fill:'#71869a',fontSize:10}} tickFormatter={value => value >= 1000 ? `${value / 1000}k` : String(value)}/><Tooltip cursor={{stroke:'#8db8ca',strokeDasharray:'3 4'}} contentStyle={{borderRadius:9,border:'1px solid #dbe5ed',fontSize:12}} labelFormatter={label => `Week of ${weekLabel(String(label))}`} formatter={(value, _name, item) => [`${Number(value).toLocaleString()} (${Number(item.payload.supply_record_count)} records)`, 'Recorded volume']}/><Area type="monotone" dataKey="total_volume_supplied" stroke="#1788b8" strokeWidth={2.5} fill="url(#supplyHistoryFill)" activeDot={{r:4,fill:'#20c7c9',stroke:'#fff',strokeWidth:2}} isAnimationActive={!reducedMotion} animationDuration={1200}/></AreaChart></ResponsiveContainer> : <div className="supply-trend-empty"><Activity size={20}/><strong>{supplyHistory.length === 1 ? 'One recorded week so far' : 'No recent supply history'}</strong><span>A weekly trend appears when multiple weeks of supply records are available.</span></div>}</div>
            {supplyView === 'weeks' && supplyHistory.length >= 2 && <p className="supply-history-note">Weeks without supply records are omitted. Values are grouped by the supply period end date.</p>}
            <div className="chart-footer"><Timestamp value={timestamps?.latest_supply_period_end} label="Latest period ended" now={now}/><Link to={`${base}/reports?report=zone-supply`}>View supply report <ArrowUpRight size={12}/></Link></div></> : <Empty title="Your supply story starts here" body="Add zones and record supply to see distribution across your network."/>}
        </section><section className="panel network-panel"><div className="panel-heading"><div><h2>A connected network</h2><p>From source to community.</p></div><Droplets size={21}/></div><ConnectedNetwork ref={connectedNetwork}/><div className="network-panel-foot"><span>Your infrastructure, connected.</span><Link to={`${base}/zones`}>Explore zones <ArrowUpRight size={14}/></Link></div></section></div>
        <div className="dashboard-grid bottom-grid"><section className="panel"><div className="panel-heading"><div><div className="inline-heading"><h2>Needs a closer look</h2><span className="count-badge">{data.counts.alerts}</span></div><p>Most recent alert: {timestamps?.latest_alert_at ? relativeTime(timestamps.latest_alert_at, now) : 'No alerts recorded'}</p></div><Link to={`${base}/alerts`} className="panel-link">All alerts <ArrowUpRight size={14}/></Link></div>{data.alerts?.length ? <div className="alert-list">{data.alerts.map(row => <Link key={row.alert_id} to={`${base}/alerts?record=${row.alert_id}`} className="alert-row"><span className={`alert-icon alert-icon-${String(row.severity).toLowerCase()}`}><Activity size={17}/></span><div><h3>{row.alert_message}</h3><span>{row.station_name} · {relativeTime(String(row.created_at), now)}</span></div><Status value={row.severity}/><ArrowUpRight size={14}/></Link>)}</div> : <Empty title="A clear view ahead" body="There are no unresolved alerts in the network."/>}</section><section className="panel"><div className="panel-heading"><div><h2>Work in motion</h2><p>{user.role_name === 'Technician' ? 'Your assigned maintenance.' : 'Open and ongoing maintenance.'}</p></div><Link to={`${base}/work-orders`} className="icon-button" aria-label="View all work orders"><MoreHorizontal size={19}/></Link></div>{data.work_orders?.length ? <div className="order-list">{data.work_orders.map(row => <Link to={`${base}/work-orders?record=${row.work_order_id}`} key={row.work_order_id} className="order-row"><span className="order-icon"><Wrench size={17}/></span><div><h3>{row.work_order_title}</h3><span>{row.assigned_username || 'Awaiting assignment'}</span><Status value={row.work_order_status}/></div></Link>)}</div> : <Empty title="All caught up" body="Open work orders will appear here."/>}</section></div></>}
      <div className="dashboard-note"><span><span className="note-wave"><Waves size={17}/></span>A well-managed network starts with a clear picture.</span><Link to={`${base}/reports`}>Explore reports <ArrowUpRight size={13}/></Link></div>
    </>}
  </div>
}
function ChevronDownIcon() { return <svg width="11" height="11" viewBox="0 0 12 12" fill="none"><path d="m3 4 3 3 3-3" stroke="currentColor" strokeWidth="1.5"/></svg> }

function dateKey(date: Date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`
}

function sensorSparkline(activity: NonNullable<Overview['sensor_activity']>, now: number) {
  const counts = new Map(activity.map(point => [String(point.activity_day).slice(0, 10), Number(point.reading_count)]))
  const today = new Date(now)
  today.setHours(0, 0, 0, 0)
  return Array.from({ length: 7 }, (_, index) => {
    const day = new Date(today)
    day.setDate(day.getDate() - (6 - index))
    return counts.get(dateKey(day)) || 0
  })
}

function sensorActivityComparison(activity: NonNullable<Overview['sensor_activity']>, now: number) {
  const today = new Date(now)
  today.setHours(0, 0, 0, 0)
  const recentStart = new Date(today)
  recentStart.setDate(recentStart.getDate() - 6)
  const previousStart = new Date(today)
  previousStart.setDate(previousStart.getDate() - 13)
  let recent = 0
  let previous = 0
  activity.forEach(point => {
    const day = String(point.activity_day).slice(0, 10)
    if (day >= dateKey(recentStart) && day <= dateKey(today)) recent += Number(point.reading_count)
    else if (day >= dateKey(previousStart) && day < dateKey(recentStart)) previous += Number(point.reading_count)
  })
  return { recent_readings: recent, previous_readings: previous }
}

function Sparkline({ points, color, label }: { points: number[]; color: string; label: string }) {
  if (points.length < 2 || !points.some(point => point > 0)) return <span className="sparkline-empty">No recent readings</span>
  const width = 104
  const height = 27
  const max = Math.max(...points, 1)
  const path = points.map((point, index) => {
    const x = (index / (points.length - 1)) * (width - 4) + 2
    const y = height - 3 - (point / max) * (height - 7)
    return `${index === 0 ? 'M' : 'L'}${x.toFixed(1)} ${y.toFixed(1)}`
  }).join(' ')
  return <svg className="metric-sparkline" viewBox={`0 0 ${width} ${height}`} role="img" aria-label={label}>
    <path d={path} fill="none" stroke={color} strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"/>
    <circle cx={(width - 2).toFixed(1)} cy={(height - 3 - (points.at(-1)! / max) * (height - 7)).toFixed(1)} r="2.3" fill={color}/>
  </svg>
}

function TrendNote({ current, previous, currentRecords, previousRecords, unit }: { current?: number; previous?: number; currentRecords?: number; previousRecords?: number; unit: 'readings' | 'volume' }) {
  if (current === undefined || previous === undefined) return <span className="trend-note trend-unavailable">Trend unavailable</span>
  if (unit === 'volume' && (!currentRecords || !previousRecords)) return <span className="trend-note trend-unavailable">Need records in both 7-day periods to compare</span>
  if (previous === 0) return <span className="trend-note trend-unavailable">{current > 0 ? `${current} ${unit} · no previous-period baseline` : 'No readings in either 7-day period'}</span>
  const change = ((current - previous) / previous) * 100
  if (change === 0) return <span className="trend-note trend-flat">No change vs prior 7 days</span>
  const increase = change > 0
  const TrendIcon = increase ? ArrowUpRight : ArrowDownRight
  const quantity = unit === 'readings' ? 'readings' : 'volume'
  return <span className={`trend-note ${increase ? 'trend-up' : 'trend-down'}`}><TrendIcon size={13}/>{Math.abs(change).toLocaleString(undefined, { maximumFractionDigits: 1 })}% {increase ? 'more' : 'less'} {quantity} vs prior 7 days</span>
}

function relativeTime(value: string | null | undefined, now: number) {
  if (!value) return 'No records yet'
  const time = new Date(value).getTime()
  if (!Number.isFinite(time)) return 'Time unavailable'
  const seconds = Math.round((time - now) / 1000)
  if (Math.abs(seconds) < 45) return seconds < 0 ? 'just now' : 'in a moment'
  const formatter = new Intl.RelativeTimeFormat(undefined, { numeric: 'auto' })
  if (Math.abs(seconds) < 3600) return formatter.format(Math.round(seconds / 60), 'minute')
  if (Math.abs(seconds) < 86400) return formatter.format(Math.round(seconds / 3600), 'hour')
  if (Math.abs(seconds) < 604800) return formatter.format(Math.round(seconds / 86400), 'day')
  return formatter.format(Math.round(seconds / 604800), 'week')
}

function absoluteTime(value: string | null | undefined) {
  if (!value) return 'No timestamp available'
  const date = new Date(value)
  return Number.isFinite(date.getTime()) ? date.toLocaleString() : 'Timestamp unavailable'
}

function Timestamp({ value, label, now }: { value?: string | null; label: string; now: number }) {
  return <span className="metric-timestamp" title={absoluteTime(value)}>{label}: <time dateTime={value || undefined}>{relativeTime(value, now)}</time></span>
}

function weekLabel(value: string) {
  const [year, month, day] = value.slice(0, 10).split('-').map(Number)
  if (!year || !month || !day) return value
  return new Date(year, month - 1, day).toLocaleDateString(undefined, { month: 'short', day: 'numeric' })
}

function AnimatedNumber({ value, reducedMotion, maximumFractionDigits = 0 }: { value: number | null; reducedMotion: boolean; maximumFractionDigits?: number }) {
  const element = useRef<HTMLElement>(null)
  const format = (current: number) => current.toLocaleString(undefined, { maximumFractionDigits })
  useEffect(() => {
    const target = element.current
    if (!target || value === null || !Number.isFinite(Number(value))) return
    if (reducedMotion) { target.textContent = format(value); return }
    const counter = { value: 0 }
    const tween = gsap.to(counter, {
      value, duration: 1.75, ease: 'power2.out',
      onUpdate: () => { if (element.current) element.current.textContent = format(counter.value) },
    })
    return () => { tween.kill() }
  }, [value, reducedMotion, maximumFractionDigits])
  return <strong ref={element}>{value === null ? '—' : reducedMotion ? format(value) : '0'}</strong>
}

const ConnectedNetwork = forwardRef<HTMLDivElement>(function ConnectedNetwork(_, ref) {
  const main = 'M48 110H104C122 110 118 72 143 72H163C184 72 178 110 198 110H252'
  const upper = 'M252 110C280 110 276 55 304 55H346'
  const middle = 'M252 110H346'
  const lower = 'M252 110C280 110 276 165 304 165H346'
  const route = `${main}${upper}${middle}${lower}`
  return <div ref={ref} className="network-map">
    <div className="map-grid"/>
    <svg className="network-illustration" viewBox="0 0 400 220" role="img" aria-label="Water flows from a source through treatment and distribution to three community connections">
      <defs><linearGradient id="network-water" x1="0" x2="1"><stop stopColor="#66e0df"/><stop offset="1" stopColor="#36a8e5"/></linearGradient></defs>
      <path className="network-pipe-base" d={route}/><path className="network-flow-line" d={route}/>
      <path className="network-motion-guide network-guide-main" d={main}/><path className="network-motion-guide network-guide-upper" d={upper}/><path className="network-motion-guide network-guide-middle" d={middle}/><path className="network-motion-guide network-guide-lower" d={lower}/>
      {[0, 1, 2].map(index => <circle key={`main-${index}`} className="network-particle" data-guide=".network-guide-main" cx="48" cy="110" r="2.5"/>)}
      <circle className="network-particle" data-guide=".network-guide-upper" cx="252" cy="110" r="2.5"/><circle className="network-particle" data-guide=".network-guide-middle" cx="252" cy="110" r="2.5"/><circle className="network-particle" data-guide=".network-guide-lower" cx="252" cy="110" r="2.5"/>
      <g className="network-node"><circle className="node-halo" cx="48" cy="110" r="24"/><circle className="node-core" cx="48" cy="110" r="17"/><path d="M40 111c4-5 8 5 12 0s8 5 12 0"/></g>
      <g className="network-node"><circle className="node-halo" cx="163" cy="72" r="22"/><circle className="node-core" cx="163" cy="72" r="16"/><path d="M163 62c-5 7-7 9-7 12a7 7 0 0 0 14 0c0-3-2-5-7-12Z"/></g>
      <g className="network-node"><circle className="node-halo" cx="252" cy="110" r="20"/><circle className="node-core" cx="252" cy="110" r="14"/><path d="M245 110h14m-7-7v14"/></g>
      <g className="network-node community-svg-node"><circle className="community-ripple" cx="346" cy="55" r="15"/><circle className="node-core" cx="346" cy="55" r="11"/><path d="m340 55 6-5 6 5v6h-12z"/></g>
      <g className="network-node community-svg-node"><circle className="community-ripple" cx="346" cy="110" r="15"/><circle className="node-core" cx="346" cy="110" r="11"/><path d="m340 110 6-5 6 5v6h-12z"/></g>
      <g className="network-node community-svg-node"><circle className="community-ripple" cx="346" cy="165" r="15"/><circle className="node-core" cx="346" cy="165" r="11"/><path d="m340 165 6-5 6 5v6h-12z"/></g>
      <text x="48" y="148">Source</text><text x="163" y="106">Treatment</text><text x="252" y="144">Distribution</text><text x="346" y="194">Community</text>
    </svg>
  </div>
})

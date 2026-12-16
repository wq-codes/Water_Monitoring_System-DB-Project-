import { useEffect, useState } from 'react'
import { Pencil, ReceiptText } from 'lucide-react'
import { useWorkspace } from '../components/WorkspaceContext'
import { api, errorMessage } from '../lib/api'
import { tariffAction } from '../lib/resources'
import { ActionDialog } from '../components/ActionDialog'
import { Empty, ErrorState, Loading } from '../components/States'
import { formatValue } from '../lib/format'
import type { Row } from '../lib/types'

export default function Tariff() {
  const { demo, user } = useWorkspace()
  const [data, setData] = useState<Row | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [open, setOpen] = useState(false)
  const [version, setVersion] = useState(0)
  useEffect(() => {
    document.title = 'Water tariff · Waterline'
    if (demo) { setData({ rate_per_unit: '45.0000', currency_code: 'PKR', updated_at: '2026-12-01T00:00:00' }); setLoading(false); return }
    const controller = new AbortController(); setLoading(true); setError('')
    api<{ data: Row }>('/tariff', { signal: controller.signal }).then(response => setData(response.data)).catch(error => { if (error.status === 404) setData(null); else if (error.name !== 'AbortError') setError(errorMessage(error)) }).finally(() => { if (!controller.signal.aborted) setLoading(false) })
    return () => controller.abort()
  }, [demo, version])
  return <><div className="page-heading"><div><span className="page-eyebrow">Simple, transparent billing</span><h1>Water tariff</h1><p>The current rate used to calculate water bills.</p></div>{user.role_name === 'Administrator' && <button className="button button-primary button-small" disabled={demo} onClick={() => setOpen(true)}><Pencil size={15}/>{data ? 'Update tariff' : 'Set tariff'}</button>}</div>{error ? <ErrorState message={error} retry={() => setVersion(version + 1)}/> : loading ? <Loading/> : <div className="tariff-layout"><section className="panel tariff-card"><span className="tariff-symbol"><ReceiptText size={28} strokeWidth={1.4}/></span><span className="section-kicker">Current flat rate</span>{data ? <><h2><span>{data.currency_code}</span>{Number(data.rate_per_unit).toLocaleString(undefined, { minimumFractionDigits: 2, maximumFractionDigits: 4 })}</h2><p>per unit of water used</p><div className="tariff-updated">Last updated {formatValue(data.updated_at, 'updated_at')}</div></> : <Empty title="No tariff set yet" body="An administrator needs to set a rate before bills can be generated."/>}</section><section className="tariff-explanation"><h2>Every bill, explained.</h2><p>Usage is the difference between the closing and opening meter readings for a billing period.</p><div className="formula">Water used <span>×</span> Rate per unit <span>=</span> Bill amount</div><p>The rate is saved with each generated bill. Updating the tariff applies to newly generated bills and keeps previous bills intact.</p><div className="info-note">This system uses a flat rate. Taxes, fixed charges, and payment tracking are not included.</div></section></div>}<ActionDialog action={open ? tariffAction : null} record={data || undefined} onClose={() => setOpen(false)} onSaved={() => setVersion(version + 1)}/></>
}

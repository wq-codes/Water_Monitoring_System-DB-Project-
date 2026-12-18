import { useEffect, useState } from 'react'
import { useParams, useSearchParams } from 'react-router-dom'
import { Dialog } from '@base-ui/react/dialog'
import { CheckCircle2, Download, LoaderCircle, Plus, RefreshCw, Search, Trash2, X } from 'lucide-react'
import { api, errorMessage } from '../lib/api'
import { getResource, rowName } from '../lib/resources'
import { demoPage } from '../lib/demo'
import { csv, formatValue, label } from '../lib/format'
import { useWorkspace } from '../components/WorkspaceContext'
import type { Action, Page, Row } from '../lib/types'
import { DataTable, downloadCsv, Pagination } from '../components/DataTable'
import { Empty, ErrorState, Loading } from '../components/States'
import { ActionDialog } from '../components/ActionDialog'
import { Status } from '../components/Status'

export default function Records() {
  const { resource: slug = '' } = useParams()
  const { demo, user } = useWorkspace()
  const [params, setParams] = useSearchParams()
  const resource = getResource(slug)
  const [page, setPage] = useState<Page | null>(null)
  const [offset, setOffset] = useState(0)
  const [query, setQuery] = useState('')
  const [status, setStatus] = useState('')
  const [error, setError] = useState('')
  const [version, setVersion] = useState(0)
  const [busy, setBusy] = useState(true)
  const [record, setRecord] = useState<Row | null>(null)
  const [pendingDelete, setPendingDelete] = useState<Row | null>(null)
  const [deleteError, setDeleteError] = useState('')
  const [deleting, setDeleting] = useState(false)
  const [action, setAction] = useState<Action | null>(null)
  const [actionRecord, setActionRecord] = useState<Row | undefined>()
  const [notice, setNotice] = useState('')
  const limit = 12
  const allowed = resource?.roles.includes(user.role_name)
  useEffect(() => { setOffset(0); setQuery(''); setStatus(''); setRecord(null); setPendingDelete(null); setDeleteError(''); setNotice('') }, [slug])
  useEffect(() => {
    if (!resource || !allowed) return
    document.title = `${resource.title} · Waterline`
    const controller = new AbortController()
    setBusy(true); setError('')
    const fetchPage = demo ? Promise.resolve(demoPage(slug, limit, offset)) : api<Page>(`/${slug}?limit=${limit}&offset=${offset}`, { signal: controller.signal })
    fetchPage.then(setPage).catch(error => { if (error.name !== 'AbortError') setError(errorMessage(error)) }).finally(() => { if (!controller.signal.aborted) setBusy(false) })
    return () => controller.abort()
  }, [slug, offset, version, demo, resource, allowed])
  useEffect(() => {
    const id = params.get('record')
    if (!id || !resource?.key || !allowed) return
    const controller = new AbortController()
    if (demo) setRecord(demoPage(slug, 500).data.find(row => String(row[resource.key]) === id) || null)
    else api<{ data: Row }>(`/${slug}/${encodeURIComponent(id)}`, { signal: controller.signal }).then(result => setRecord(result.data)).catch(error => { if (error.name !== 'AbortError') setError(errorMessage(error)) })
    return () => controller.abort()
  }, [params, slug, resource, demo, allowed])
  if (!resource) return <Empty title="This page doesn’t exist" body="Choose a page from the workspace navigation."/>
  if (!allowed) return <ErrorState message="Your role does not have access to these records."/>
  const visible = (page?.data || []).filter(row => (!query || Object.values(row).some(value => String(value ?? '').toLowerCase().includes(query.toLowerCase()))) && (!status || Object.entries(row).some(([key, value]) => (key.endsWith('_status') || key === 'severity') && value === status)))
  const statuses = Array.from(new Set((page?.data || []).flatMap(row => Object.entries(row).filter(([key]) => key.endsWith('_status') || key === 'severity').map(([, value]) => String(value)))))
  const startAction = (action: Action, row?: Row) => { setRecord(null); setActionRecord(row); setAction(action); setNotice('') }
  const closeRecord = () => { setRecord(null); if (params.has('record')) setParams({}, { replace: true }) }
  const canCreate = resource.create?.roles.includes(user.role_name)
  const canDelete = resource.deletable === true && user.role_name === 'Administrator'
  const requestDelete = (row: Row) => { setDeleteError(''); setPendingDelete(row) }
  const confirmDelete = async () => {
    if (!pendingDelete || !canDelete || demo || deleting) return
    const id = pendingDelete[resource.key]
    if (id == null) return
    setDeleting(true); setDeleteError('')
    try {
      await api(`/${slug}/${encodeURIComponent(String(id))}`, { method: 'DELETE' })
      setPendingDelete(null)
      setNotice(`${resource.singular} deleted successfully.`)
      setVersion(current => current + 1)
    } catch (cause) {
      setDeleteError(errorMessage(cause))
    } finally {
      setDeleting(false)
    }
  }
  return <><div className="page-heading"><div><span className="page-eyebrow">{resource.group}</span><h1>{resource.title}</h1><p>{resource.description}</p></div><div className="heading-actions">{canCreate && <button className="button button-primary button-small" disabled={demo} title={demo ? 'Sign in to add records' : undefined} onClick={() => startAction(resource.create!)}><Plus size={16}/>{resource.create!.label}</button>}</div></div>{notice && <div className="notice-banner" role="status"><CheckCircle2 size={18}/>{notice}<button className="icon-button" aria-label="Dismiss notification" onClick={() => setNotice('')}><X size={16}/></button></div>}<section className="panel records-panel"><div className="table-toolbar"><div className="search-input"><Search size={16}/><input aria-label="Search this page" placeholder="Search this page…" value={query} onChange={event => setQuery(event.target.value)}/>{query && <button className="icon-button" aria-label="Clear search" onClick={() => setQuery('')}><X size={14}/></button>}</div>{statuses.length > 0 && <select aria-label="Filter status on this page" className="compact-select" value={status} onChange={event => setStatus(event.target.value)}><option value="">All statuses</option>{statuses.map(status => <option key={status} value={status}>{status}</option>)}</select>}<div className="toolbar-right"><button className="icon-button" aria-label="Refresh records" disabled={busy} onClick={() => setVersion(version + 1)}><RefreshCw size={16} className={busy ? 'spin' : ''}/></button><button className="button button-outline button-small" disabled={!visible.length} onClick={() => downloadCsv(csv(visible, resource.columns), `waterline-${slug}-page-${offset / limit + 1}.csv`)}><Download size={15}/><span>Export page</span></button></div></div>{error ? <ErrorState message={error} retry={() => setVersion(version + 1)}/> : busy ? <Loading label={`Loading ${resource.title.toLowerCase()}…`}/> : visible.length ? <DataTable rows={visible} columns={resource.columns} rowKey={resource.key} onView={setRecord} onDelete={canDelete && !demo ? requestDelete : undefined}/> : <Empty title={query || status ? 'No matches on this page' : `No ${resource.title.toLowerCase()} yet`} body={query || status ? 'Try another search or clear the page filters.' : canCreate ? `Use “${resource.create?.label}” to add your first record.` : 'Records will appear here when your team adds them.'}/>}<Pagination offset={offset} limit={limit} count={page?.data.length || 0} hasMore={page?.has_more || false} onPage={setOffset} loading={busy}/></section><p className="table-help">Search and status filters apply to the current page. Use Reports for date and cross-record filters.</p>
    <Dialog.Root open={Boolean(record)} onOpenChange={open => { if (!open) closeRecord() }}><Dialog.Portal><Dialog.Backdrop className="dialog-backdrop"/><Dialog.Popup className="action-dialog record-dialog">{record && <><div className="dialog-heading"><div><span className="section-kicker">{resource.singular}{resource.key && ` #${record[resource.key]}`}</span><Dialog.Title>{rowName(record)}</Dialog.Title></div><Dialog.Close className="icon-button" aria-label="Close record"><X size={20}/></Dialog.Close></div><Dialog.Description className="dialog-description">Record details from your {demo ? 'example ' : ''}water network.</Dialog.Description><dl className="record-details">{Object.entries(record).map(([key, value]) => <div key={key}><dt>{label(key)}</dt><dd>{key.endsWith('_status') || key === 'severity' ? <Status value={value}/> : formatValue(value, key)}</dd></div>)}</dl>{resource.actions?.some(action => action.roles.includes(user.role_name)) && <div className="record-actions">{resource.actions.filter(action => action.roles.includes(user.role_name)).map(action => <button className="button button-outline button-small" key={action.path} disabled={demo} onClick={() => startAction(action, record)}>{action.label}</button>)}</div>}</>}</Dialog.Popup></Dialog.Portal></Dialog.Root>
    <Dialog.Root open={Boolean(pendingDelete)} onOpenChange={open => { if (!open && !deleting) { setPendingDelete(null); setDeleteError('') } }}><Dialog.Portal><Dialog.Backdrop className="dialog-backdrop"/><Dialog.Popup className="action-dialog delete-dialog">{pendingDelete && <><div className="dialog-heading"><div><span className="section-kicker">Delete {resource.singular.toLowerCase()}</span><Dialog.Title>Delete this {resource.singular.toLowerCase()}?</Dialog.Title></div><Dialog.Close className="icon-button" aria-label="Close delete confirmation" disabled={deleting}><X size={20}/></Dialog.Close></div><Dialog.Description className="dialog-description">You’re about to delete <strong>{rowName(pendingDelete)}</strong>. Records that depend on it will be kept, and deletion will be blocked if any are linked.</Dialog.Description>{deleteError && <div className="error-banner" role="alert">{deleteError}</div>}<div className="dialog-actions"><button type="button" className="button button-outline" onClick={() => { setPendingDelete(null); setDeleteError('') }} disabled={deleting}>Cancel</button><button type="button" className="button button-delete" onClick={confirmDelete} disabled={deleting}>{deleting ? <LoaderCircle size={17} className="spin"/> : <Trash2 size={16}/>}{deleting ? 'Checking links…' : 'Delete'}</button></div></>}</Dialog.Popup></Dialog.Portal></Dialog.Root>
    <ActionDialog action={action} record={actionRecord} recordId={actionRecord?.[resource.key] ?? undefined} onClose={() => { setAction(null); if (params.has('record')) setParams({}, { replace: true }) }} onSaved={message => { setNotice(message); setVersion(version + 1) }}/>
  </>
}

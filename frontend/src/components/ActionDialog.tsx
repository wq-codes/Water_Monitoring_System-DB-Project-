import { useState } from 'react'
import { Dialog } from '@base-ui/react/dialog'
import { CheckCircle2, LoaderCircle, X } from 'lucide-react'
import { api, ApiError, errorMessage } from '../lib/api'
import { serializeForm } from '../lib/format'
import type { Action, Row } from '../lib/types'
import { FieldControl } from './Fields'

export function ActionDialog({ action, record, recordId, onClose, onSaved }: { action: Action | null; record?: Row; recordId?: string | number; onClose: () => void; onSaved: (message: string) => void }) {
  return <Dialog.Root open={Boolean(action)} onOpenChange={open => { if (!open) onClose() }}><Dialog.Portal><Dialog.Backdrop className="dialog-backdrop"/><Dialog.Popup className="action-dialog">{action && <ActionForm key={action.path + recordId} action={action} record={record} recordId={recordId} onClose={onClose} onSaved={onSaved}/>}</Dialog.Popup></Dialog.Portal></Dialog.Root>
}

function ActionForm({ action, record, recordId, onClose, onSaved }: { action: Action; record?: Row; recordId?: string | number; onClose: () => void; onSaved: (message: string) => void }) {
  const [values, setValues] = useState<Record<string, string>>(() => Object.fromEntries(action.fields.map(field => [field.name, record?.[field.name] == null ? '' : String(record[field.name])])) )
  const [error, setError] = useState('')
  const [fieldErrors, setFieldErrors] = useState<Record<string, string>>({})
  const [saving, setSaving] = useState(false)
  const [done, setDone] = useState(false)
  async function submit(event: React.FormEvent) {
    event.preventDefault(); setError(''); setFieldErrors({})
    if (action.path === '/alerts' && Boolean(values.sensor_reading_id) === Boolean(values.sample_result_id)) { setError('Choose exactly one sensor reading or sample result.'); return }
    if (values.period_start && values.period_end && (action.path === '/bills' ? values.period_end <= values.period_start : values.period_end < values.period_start)) { setError('The period end must follow the period start.'); return }
    setSaving(true)
    try {
      await api(action.path.replace('{id}', String(recordId)), { method: action.method, body: JSON.stringify(serializeForm(action.fields, values)) })
      setDone(true); onSaved(action.success)
    } catch (error) {
      setError(errorMessage(error))
      if (error instanceof ApiError) setFieldErrors(Object.fromEntries(error.details.map(detail => [String(detail.location.at(-1)), detail.message])))
    } finally { setSaving(false) }
  }
  return <><div className="dialog-heading"><div><span className="section-kicker">{recordId ? `Record #${recordId}` : 'New record'}</span><Dialog.Title>{action.label}</Dialog.Title></div><Dialog.Close className="icon-button" aria-label="Close form" disabled={saving}><X size={20}/></Dialog.Close></div><Dialog.Description className="dialog-description">{done ? 'Your changes are saved and ready to view.' : 'Add the details below. Required fields have no optional label.'}</Dialog.Description>{done ? <div className="success-panel" role="status"><CheckCircle2 size={40}/><h3>All set.</h3><p>{action.success}</p><button className="button button-primary" onClick={onClose}>Done</button></div> : <form onSubmit={submit}><div className="form-grid">{action.fields.map((field, index) => <FieldControl key={field.name} field={field} value={values[field.name] || ''} autoFocus={index === 0} error={fieldErrors[field.name]} onChange={value => setValues(current => ({ ...current, [field.name]: value }))}/>)}</div>{error && <div role="alert" className="error-banner">{error}</div>}<div className="dialog-actions"><button type="button" className="button button-outline" onClick={onClose} disabled={saving}>Cancel</button><button className="button button-primary" disabled={saving}>{saving && <LoaderCircle size={17} className="spin"/>}{saving ? 'Saving…' : action.label}</button></div></form>}</>
}

import { useEffect, useState } from 'react'
import { api, errorMessage } from '../lib/api'
import { rowName } from '../lib/resources'
import { useAuth } from '../lib/auth'
import type { Field, Page, Row } from '../lib/types'

export function FieldControl({ field, value, onChange, error, autoFocus = false }: { field: Field; value: string; onChange: (value: string) => void; error?: string; autoFocus?: boolean }) {
  const [rows, setRows] = useState<Row[]>([])
  const [loading, setLoading] = useState(Boolean(field.lookup))
  const [failed, setFailed] = useState('')
  const [manual, setManual] = useState(false)
  const [more, setMore] = useState(false)
  const { user } = useAuth()
  useEffect(() => {
    if (!field.lookup) return
    const controller = new AbortController()
    setLoading(true)
    Promise.all([
      api<Page>(`/${field.lookup}?limit=500`, { signal: controller.signal }),
      field.lookup === 'users' ? api<Page>('/roles', { signal: controller.signal }) : Promise.resolve(null),
    ]).then(([data, roles]) => {
      let choices = data.data
      if (roles) {
        const roleName = field.label === 'Operator' ? 'Operator' : 'Technician'
        const role = roles.data.find(row => row.role_name === roleName)
        choices = choices.filter(row => row.role_id === role?.role_id && row.account_status === 'Active')
      }
      if (field.lookup === 'zones' && user?.role_name === 'Operator') choices = choices.filter(row => row.operator_user_id === user.user_id)
      setRows(choices); setMore(data.has_more); setFailed('')
    }).catch(error => { if (error.name !== 'AbortError') setFailed(errorMessage(error)) }).finally(() => { if (!controller.signal.aborted) setLoading(false) })
    return () => controller.abort()
  }, [field.lookup, field.label, user])
  const id = `field-${field.name}`
  const shared = { id, name: field.name, value, required: field.required, onChange: (event: React.ChangeEvent<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>) => onChange(event.target.value), 'aria-invalid': Boolean(error), 'aria-describedby': `${id}-hint`, autoFocus }
  let control
  if (field.lookup && !manual) {
    control = <select {...shared} disabled={loading}><option value="">{loading ? 'Loading records…' : 'Select ' + field.label.toLowerCase()}</option>{rows.map(row => <option key={String(Object.values(row)[0])} value={String(Object.values(row)[0])}>{rowName(row)} · #{Object.values(row)[0]}</option>)}</select>
  } else if (field.type === 'select') control = <select {...shared}><option value="">Select {field.label.toLowerCase()}</option>{field.options?.map(option => <option key={option} value={option}>{option}</option>)}</select>
  else if (field.type === 'textarea') control = <textarea {...shared} maxLength={field.maxLength} rows={3}/>
  else control = <input {...shared} type={field.type === 'decimal' ? 'text' : field.type || 'text'} inputMode={field.type === 'decimal' ? 'decimal' : field.type === 'number' ? 'numeric' : undefined} min={field.min} max={field.type === 'number' ? Number.MAX_SAFE_INTEGER : undefined} maxLength={field.maxLength} step={field.type === 'datetime-local' ? '1' : field.type === 'number' ? '1' : field.step} minLength={field.type === 'password' ? 10 : undefined} autoComplete={field.type === 'password' ? 'new-password' : field.type === 'email' ? 'email' : 'off'} />
  return <div className={`form-field ${field.type === 'textarea' ? 'field-full' : ''}`}><label htmlFor={id}>{field.label}{!field.required && <span>Optional</span>}</label>{control}<div id={`${id}-hint`} className={error || failed ? 'field-error' : 'field-hint'}>{error || failed || field.hint}{field.lookup && !loading && !failed && !rows.length && ' No records available yet.'}</div>{field.lookup && <button className="field-toggle" type="button" onClick={() => setManual(!manual)}>{manual ? 'Choose from list' : more ? 'More than 500 records — enter an ID' : 'Enter a record ID instead'}</button>}</div>
}

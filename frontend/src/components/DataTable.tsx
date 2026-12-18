import type { Row } from '../lib/types'
import { formatValue, label } from '../lib/format'
import { Status } from './Status'
import { ChevronLeft, ChevronRight, Eye, Trash2 } from 'lucide-react'

export function DataTable({ rows, columns, onView, onDelete, rowKey = '' }: { rows: Row[]; columns: string[]; onView?: (row: Row) => void; onDelete?: (row: Row) => void; rowKey?: string }) {
  const hasActions = onView || onDelete
  return <div className="table-scroll"><table className="data-table"><thead><tr>{columns.map(key => <th key={key} scope="col">{label(key)}</th>)}{hasActions && <th scope="col"><span className="sr-only">Actions</span></th>}</tr></thead><tbody>{rows.map((row, index) => <tr key={String(row[rowKey] ?? index)}>{columns.map((key, index) => <td key={key} className={index === 0 ? 'primary-cell' : ''}>{key.endsWith('_status') || key === 'severity' ? <Status value={row[key]}/> : <span>{formatValue(row[key], key)}</span>}</td>)}{hasActions && <td className="table-row-actions">{onView && <button className="icon-button table-view" aria-label={`View record ${row[rowKey] ?? index + 1}`} onClick={() => onView(row)}><Eye size={16}/></button>}{onDelete && <button className="icon-button table-delete" aria-label={`Delete record ${row[rowKey] ?? index + 1}`} onClick={() => onDelete(row)}><Trash2 size={16}/></button>}</td>}</tr>)}</tbody></table></div>
}
export function Pagination({ offset, limit, count, hasMore, onPage, loading }: { offset: number; limit: number; count: number; hasMore: boolean; onPage: (offset: number) => void; loading?: boolean }) {
  return <div className="pagination"><span>{count ? `Showing ${offset + 1}–${offset + count}` : 'No records on this page'}</span><div><button className="pagination-button" disabled={offset === 0 || loading} onClick={() => onPage(Math.max(0, offset - limit))}><ChevronLeft size={15}/>Previous</button><span className="page-number">{Math.floor(offset / limit) + 1}</span><button className="pagination-button" disabled={!hasMore || loading} onClick={() => onPage(offset + limit)}>Next<ChevronRight size={15}/></button></div></div>
}
export function downloadCsv(contents: string, filename: string) {
  const url = URL.createObjectURL(new Blob(['\uFEFF' + contents], { type: 'text/csv;charset=utf-8;' }))
  const anchor = document.createElement('a'); anchor.href = url; anchor.download = filename; anchor.click(); URL.revokeObjectURL(url)
}

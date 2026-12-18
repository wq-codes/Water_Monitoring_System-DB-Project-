export type Role = 'Administrator' | 'Operator' | 'Technician' | 'Consumer'
export interface User { user_id: number; username: string; email: string; role_name: Role; account_status: string; consumer_id: number | null; created_at: string }
export type Row = Record<string, string | number | null>
export interface Page { data: Row[]; limit: number; offset: number; has_more: boolean }
export interface TokenResponse { access_token: string; expires_in: number; user: User }
export interface Field {
  name: string; label: string; type?: 'text' | 'number' | 'decimal' | 'date' | 'datetime-local' | 'email' | 'password' | 'textarea' | 'select'
  required?: boolean; options?: string[]; lookup?: string; maxLength?: number; min?: number; step?: string; hint?: string
}
export interface Action { label: string; path: string; method: 'POST' | 'PUT' | 'PATCH'; fields: Field[]; roles: Role[]; success: string }
export interface Resource { slug: string; title: string; singular: string; description: string; group: string; key: string; columns: string[]; roles: Role[]; create?: Action; actions?: Action[]; filter?: string; deletable?: boolean }

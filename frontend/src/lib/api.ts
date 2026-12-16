import type { TokenResponse } from './types'

const base = (import.meta.env.VITE_API_URL || '').replace(/\/$/, '')
const tokenKey = 'waterline.access'
let token: string | null = sessionStorage.getItem(tokenKey)

export class ApiError extends Error {
  status: number
  details: { location: (string | number)[]; message: string }[]
  constructor(status: number, message: string, details = []) { super(message); this.status = status; this.details = details }
}

export function setToken(value: string | null) {
  token = value
  if (value) sessionStorage.setItem(tokenKey, value)
  else sessionStorage.removeItem(tokenKey)
}
export const hasToken = () => Boolean(token)

export async function api<T>(path: string, options: RequestInit = {}): Promise<T> {
  let response: Response
  try {
    response = await fetch(`${base}/api/v1${path}`, {
      ...options,
      headers: { ...(options.body ? { 'Content-Type': 'application/json' } : {}), ...(token ? { Authorization: `Bearer ${token}` } : {}), ...options.headers },
    })
  } catch (error) {
    if (error instanceof DOMException && error.name === 'AbortError') throw error
    throw new ApiError(0, 'Cannot reach the server. Check your connection and try again.')
  }
  const body = await response.json().catch(() => null)
  if (!response.ok) {
    if (response.status === 401 && !path.startsWith('/auth/login')) {
      setToken(null)
      window.dispatchEvent(new Event('waterline:session-ended'))
    }
    throw new ApiError(response.status, body?.error?.message || 'The request could not be completed. Please try again.', body?.error?.details)
  }
  if (body === null) throw new ApiError(502, 'The server returned an unreadable response.')
  return body as T
}

export async function signIn(username: string, password: string) {
  const data = await api<TokenResponse>('/auth/login', { method: 'POST', body: JSON.stringify({ username, password }) })
  setToken(data.access_token)
  return data.user
}

export function errorMessage(error: unknown) { return error instanceof Error ? error.message : 'Something went wrong. Please try again.' }

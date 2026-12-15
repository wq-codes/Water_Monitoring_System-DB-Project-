import { createContext, useContext, useEffect, useState } from 'react'
import type { ReactNode } from 'react'
import { api, hasToken, setToken } from './api'
import type { User } from './types'

const AuthContext = createContext<{ user: User | null; loading: boolean; setUser: (user: User | null) => void; logout: () => void }>({ user: null, loading: true, setUser: () => {}, logout: () => {} })
export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null)
  const [loading, setLoading] = useState(hasToken())
  useEffect(() => {
    if (hasToken()) api<User>('/auth/me').then(setUser).catch(() => setToken(null)).finally(() => setLoading(false))
    const ended = () => { setUser(null); setLoading(false) }
    window.addEventListener('waterline:session-ended', ended)
    return () => window.removeEventListener('waterline:session-ended', ended)
  }, [])
  const logout = () => { setToken(null); setUser(null) }
  return <AuthContext.Provider value={{ user, loading, setUser, logout }}>{children}</AuthContext.Provider>
}
export const useAuth = () => useContext(AuthContext)

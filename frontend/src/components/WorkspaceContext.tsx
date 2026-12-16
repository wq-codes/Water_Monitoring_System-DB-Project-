import { createContext, useContext } from 'react'
import type { User } from '../lib/types'
export const WorkspaceContext = createContext<{ demo: boolean; user: User; base: string }>({ demo: false, user: {} as User, base: '/workspace' })
export const useWorkspace = () => useContext(WorkspaceContext)

import { Link } from 'react-router-dom'
export function Brand({ small = false }: { small?: boolean }) {
  return <Link to="/" className={`brand ${small ? 'brand-small' : ''}`} aria-label="Waterline home"><svg viewBox="0 0 36 36" fill="none" aria-hidden="true"><path d="M5 11v11a6 6 0 0 0 12 0v-9a6 6 0 0 1 12 0v13" stroke="currentColor" strokeWidth="4.5" strokeLinecap="round"/><circle cx="29" cy="27" r="2.5" fill="var(--sky)"/></svg><span>waterline<span className="brand-period">.</span></span></Link>
}

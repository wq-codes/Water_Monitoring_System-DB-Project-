import { useState } from 'react'
import { Link, Navigate, useNavigate } from 'react-router-dom'
import { Eye, EyeOff, LoaderCircle, Waves } from 'lucide-react'
import { Brand } from '../components/Brand'
import { api, ApiError, errorMessage, signIn } from '../lib/api'
import { useAuth } from '../lib/auth'
import { registerFields } from '../lib/resources'
import { serializeForm } from '../lib/format'
import { FieldControl } from '../components/Fields'

export default function Auth({ register = false }: { register?: boolean }) {
  const { user, setUser, loading } = useAuth()
  const navigate = useNavigate()
  const [values, setValues] = useState<Record<string, string>>({})
  const [showPassword, setShowPassword] = useState(false)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')
  const [fieldErrors, setFieldErrors] = useState<Record<string, string>>({})
  const [registered, setRegistered] = useState(false)
  if (user && !loading) return <Navigate to="/workspace" replace/>
  async function submit(event: React.FormEvent) {
    event.preventDefault(); setError(''); setFieldErrors({}); setBusy(true)
    try {
      if (register) {
        await api('/auth/register', { method: 'POST', body: JSON.stringify(serializeForm(registerFields, values)) })
        setRegistered(true)
      } else {
        setUser(await signIn(values.username || '', values.password || '')); navigate('/workspace', { replace: true })
      }
    } catch (error) {
      setError(errorMessage(error))
      if (error instanceof ApiError) setFieldErrors(Object.fromEntries(error.details.map(detail => [String(detail.location.at(-1)), detail.message])))
    } finally { setBusy(false) }
  }
  return <main className="auth-page"><section className="auth-aside"><Brand/><div><div className="auth-water-mark"><Waves size={90} strokeWidth={0.7}/></div><h2>Good things<br />flow together.</h2><p>A connected view of your water.<br />A better way to take care of it.</p></div><span>Waterline · Water resource management</span><div className="auth-pipes" aria-hidden="true"><i/><i/><i/><i/></div></section><section className="auth-content"><Link to="/" className="auth-home">Back to Waterline</Link><div className={`auth-card ${register ? 'register-card' : ''}`}><span className="section-kicker">Your water, connected</span><h1>{registered ? 'You’re connected.' : register ? 'Create your account' : 'Welcome back.'}</h1><p>{registered ? 'Your consumer account is ready. Sign in to view your meters, usage, and bills.' : register ? 'A personal view of your water usage and bills.' : 'Sign in to see what’s flowing.'}</p>{registered ? <Link to="/login" className="button button-primary">Continue to sign in</Link> : <form onSubmit={submit}>{register ? <div className="form-grid">{registerFields.map(field => <FieldControl key={field.name} field={field} value={values[field.name] || ''} error={fieldErrors[field.name]} onChange={value => setValues(current => ({...current, [field.name]: value}))}/>)}</div> : <><div className="form-field"><label htmlFor="login-username">Username or email</label><input id="login-username" name="username" value={values.username || ''} onChange={event => setValues({...values, username: event.target.value})} autoComplete="username" required maxLength={254} placeholder="Enter your username or email"/></div><div className="form-field"><label htmlFor="login-password">Password</label><div className="password-input"><input id="login-password" name="password" type={showPassword ? 'text' : 'password'} value={values.password || ''} onChange={event => setValues({...values, password: event.target.value})} autoComplete="current-password" required maxLength={128} placeholder="Enter your password"/><button type="button" className="icon-button" aria-label={showPassword ? 'Hide password' : 'Show password'} onClick={() => setShowPassword(!showPassword)}>{showPassword ? <EyeOff size={18}/> : <Eye size={18}/>}</button></div></div></>}{error && <div className="error-banner" role="alert">{error}</div>}<button className="button button-primary auth-submit" disabled={busy}>{busy && <LoaderCircle className="spin" size={18}/ >}{busy ? 'Please wait…' : register ? 'Create account' : 'Sign in'}</button></form>}{!registered && <div className="auth-switch">{register ? 'Already connected?' : 'New to Waterline?'} <Link to={register ? '/login' : '/register'}>{register ? 'Sign in' : 'Create an account'}</Link></div>}<div className="auth-info">{register ? 'Team members receive their account from an administrator.' : 'Need access or password help? Contact your system administrator.'}</div></div><div className="auth-bottom"><span>Built around your water.</span><Link to="/preview">Explore the demo</Link></div></section></main>
}

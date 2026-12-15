import { lazy, Suspense } from 'react'
import { createRoot } from 'react-dom/client'
import { BrowserRouter, Link, Route, Routes } from 'react-router-dom'
import { AuthProvider } from './lib/auth'
import { Loading } from './components/States'
import './styles.css'
import './workspace.css'

const Landing = lazy(() => import('./pages/Landing'))
const Auth = lazy(() => import('./pages/Auth'))
const Workspace = lazy(() => import('./pages/Workspace'))
const Dashboard = lazy(() => import('./pages/Dashboard'))
const Records = lazy(() => import('./pages/Records'))
const Reports = lazy(() => import('./pages/Reports'))
const Tariff = lazy(() => import('./pages/Tariff'))

createRoot(document.getElementById('root')!).render(
  <BrowserRouter><AuthProvider><Suspense fallback={<Loading/>}><Routes>
    <Route path="/" element={<Landing/>}/>
    <Route path="/login" element={<Auth key="login"/>}/>
    <Route path="/register" element={<Auth register key="register"/>}/>
    {['workspace','preview'].map(path => <Route key={path} path={path} element={<Workspace demo={path === 'preview'}/>}><Route index element={<Dashboard/>}/><Route path="reports" element={<Reports/>}/><Route path="tariff" element={<Tariff/>}/><Route path=":resource" element={<Records/>}/></Route>)}
    <Route path="*" element={<div className="not-found"><h1>A little off course.</h1><p>This page doesn’t exist.</p><Link to="/" className="button button-primary">Return to Waterline</Link></div>}/>
  </Routes></Suspense></AuthProvider></BrowserRouter>,
)

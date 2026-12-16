import { lazy, Suspense, useEffect, useRef, useState } from 'react'
import { Link } from 'react-router-dom'
import { Activity, ArrowDown, Check, Droplets, Menu, MoveUpRight, Network, ShieldCheck, Waves, X } from 'lucide-react'
import gsap from 'gsap'
import { ScrollTrigger } from 'gsap/ScrollTrigger'
import Lenis from 'lenis'
import { Brand } from '../components/Brand'
import { useAuth } from '../lib/auth'

const WaterNetwork = lazy(() => import('../components/WaterNetwork'))
gsap.registerPlugin(ScrollTrigger)

export default function Landing() {
  const page = useRef<HTMLDivElement>(null)
  const [stage, setStage] = useState(0)
  const [menu, setMenu] = useState(false)
  const { user } = useAuth()
  useEffect(() => {
    document.title = 'Waterline — Every drop, connected.'
    const media = gsap.matchMedia()
    media.add('(prefers-reduced-motion: no-preference)', () => {
      const lenis = new Lenis({ duration: 1.1, smoothWheel: true, anchors: true })
      lenis.on('scroll', ScrollTrigger.update)
      const tick = (time: number) => lenis.raf(time * 1000)
      gsap.ticker.add(tick)
      const story = ScrollTrigger.create({ trigger: '#network-story', start: 'top top', end: 'bottom bottom', onUpdate: self => setStage(self.progress < 0.34 ? 0 : self.progress < 0.68 ? 1 : 2) })
      gsap.from('.hero-intro > *', { opacity: 0, y: 18, stagger: 0.06, duration: 0.8, ease: 'power3.out', clearProps: 'all' })
      return () => { gsap.ticker.remove(tick); lenis.destroy(); story.kill() }
    }, page)
    return () => media.revert()
  }, [])
  const stages = [
    { title: <>Every drop.<br />Connected.</>, body: 'From the source to the streets you serve. One clear view of your water, your network, and the people who depend on it.', label: 'A better flow starts here', name: 'Source', caption: 'It starts with a reliable source.' },
    { title: <>Clarity at<br />every stage.</>, body: 'Follow water through treatment. Connect sensor readings, quality samples, and the teams keeping your network in balance.', label: 'Know what flows through', name: 'Treatment', caption: 'Treatment brings quality into focus.' },
    { title: <>Built to reach<br />everyone.</>, body: 'Connect reservoirs to neighbourhoods. Record every supply, respond to issues, and see the complete journey of your water.', label: 'A network that comes together', name: 'Distribution', caption: 'A complete network. A shared responsibility.' },
  ]
  return <div ref={page} className="landing">
    <a href="#main" className="skip-link">Skip to content</a>
    <header className="landing-header"><Brand /><nav className={menu ? 'landing-nav is-open' : 'landing-nav'} aria-label="Main navigation"><a href="#network-story" onClick={() => setMenu(false)}>The network</a><a href="#approach" onClick={() => setMenu(false)}>How it works</a><Link to="/preview" onClick={() => setMenu(false)}>Explore workspace <MoveUpRight size={14} /></Link></nav><Link className="button button-small button-ink" to={user ? '/workspace' : '/login'}>{user ? 'Open workspace' : 'Sign in'}<span className="button-dot" /></Link><button className="icon-button mobile-menu-toggle" aria-label={menu ? 'Close navigation' : 'Open navigation'} aria-expanded={menu} onClick={() => setMenu(!menu)}>{menu ? <X /> : <Menu />}</button></header>
    <main id="main">
      <section id="network-story" className="network-story">
        <div className="story-sticky">
          <div className="hero-copy"><div className="hero-intro" key={stage}>
            <div className="hero-eyebrow"><span className="tiny-pipe" />{stages[stage].label}</div>
            <h1>{stages[stage].title}</h1><p>{stages[stage].body}</p>
            <div className="hero-actions"><Link className="button button-primary" to={user ? '/workspace' : '/login'}>Enter your workspace <MoveUpRight size={17} /></Link><a className="text-link" href="#approach">See how it flows</a></div>
          </div><div className="hero-footnote"><span className="scroll-icon"><ArrowDown size={16} /></span><span>Scroll to connect the network</span></div></div>
          <div className="hero-visual"><div className="visual-orbit orbit-one" /><div className="visual-orbit orbit-two" /><Suspense fallback={<div className="scene-loading">Preparing your network<span /></div>}><WaterNetwork /></Suspense><div className="scene-tag source-tag"><span className="tag-dot" />Source water</div><div className="scene-tag supply-tag"><span className="tag-dot" />Community supply</div><div className="scene-caption"><span>Water, from start to finish</span><span>Scroll to assemble <span className="mini-plus">+</span></span></div></div>
          <div className="story-progress" aria-label="Water journey"><div className="progress-caption"><Network size={17}/><span>{stages[stage].caption}</span></div><div className="stage-markers">{stages.map((item, index) => <button key={item.name} className={stage === index ? 'active' : ''} aria-current={stage === index ? 'step' : undefined} onClick={() => { const section = document.getElementById('network-story')!; window.scrollTo({ top: section.offsetTop + (section.offsetHeight - window.innerHeight) * [0, 0.48, 1][index], behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'instant' : 'smooth' }); setStage(index) }}><span>{index + 1}</span>{item.name}</button>)}</div></div>
        </div>
      </section>
      <section id="approach" className="approach section-wrap"><div className="section-heading"><span className="section-kicker"><span className="line-icon" />A connected way to work</span><h2>A complex network.<br />A clearer perspective.</h2><p>Everything your team needs to keep water moving, brought into one considered workspace.</p></div><div className="approach-grid">
        <article className="approach-item"><div className="feature-diagram network-mini"><span /><span /><span /><span /><i /><i /></div><div><Network size={22}/><h3>Know your network</h3><p>Connect sources, treatment plants, reservoirs, and zones. See how every part belongs.</p></div></article>
        <article className="approach-item"><div className="feature-diagram quality-mini"><svg viewBox="0 0 300 100"><path d="M0 65H28L48 58 70 67 95 40 112 48 132 20 149 55 170 48 190 61 212 43 240 49 270 32 300 38" fill="none" stroke="#0582ca" strokeWidth="2.5"/><path d="M0 80H300M0 50H300M0 20H300" stroke="#e4ecf1" strokeDasharray="4 6"/></svg><span><span className="tag-dot"/>Quality, in view</span></div><div><Activity size={22}/><h3>Keep quality in focus</h3><p>Review sensor readings and sample results. Give every alert a clear next step.</p></div></article>
        <article className="approach-item"><div className="feature-diagram supply-mini"><div><Droplets size={19}/><span>Source</span><Check size={15}/></div><div><Waves size={19}/><span>Supply</span><Check size={15}/></div><div><ShieldCheck size={19}/><span>Community</span><Check size={15}/></div></div><div><Droplets size={22}/><h3>Account for every drop</h3><p>Record supply and meter usage. Turn readings into bills that are easy to understand.</p></div></article>
      </div></section>
      <section className="workspace-preview section-wrap"><div className="preview-intro"><span className="section-kicker">Made for the people behind the flow</span><h2>Less searching.<br />More understanding.</h2><p>A calm workspace for administrators, operators, technicians, and the communities they serve.</p><Link to="/preview" className="button button-outline">Explore the demo <MoveUpRight size={16}/></Link><span className="demo-note">An interactive preview with example data</span></div><Link className="preview-window" to="/preview" aria-label="Open the example workspace"><div className="window-top"><span/><span/><span/><p>Waterline workspace</p></div><div className="preview-dashboard"><div className="preview-side"><span className="brand brand-small">waterline.</span><span className="selected">Overview</span><span>Water network</span><span>Monitoring</span><span>Operations</span></div><div className="preview-content"><span className="muted">Your network, at a glance</span><h3>A good day to keep things flowing.</h3><div className="preview-metrics"><div><span>Distribution zones</span><strong>6</strong></div><div><span>Monitoring stations</span><strong>12</strong></div><div><span>Open alerts</span><strong>3</strong></div></div><div className="preview-chart"><div>Water supplied by zone<span>Example data</span></div><div className="preview-bars">{[52,76,43,89,65,57].map((n,i)=><div key={i}><span style={{height: `${n}%`}}/><small>{['North','Central','East','South','West','River'][i]}</small></div>)}</div></div></div></div></Link></section>
      <section className="closing section-wrap"><div className="closing-symbol"><Droplets size={32} strokeWidth={1.4}/></div><h2>Good water management<br />starts with a clear view.</h2><Link to={user ? '/workspace' : '/register'} className="button button-primary">{user ? 'Open your workspace' : 'Get connected'}<MoveUpRight size={17}/></Link><p>Already part of the team? <Link to="/login">Sign in</Link></p></section>
    </main><footer className="landing-footer section-wrap"><Brand/><span>Thoughtfully connected. Responsibly managed.</span><span>Water resource management</span></footer>
  </div>
}

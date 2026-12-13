import type { FormEvent, ReactNode } from 'react'
import { useState } from 'react'
import { Link, useNavigate } from 'react-router-dom'
import { ArrowRight, Building2, LockKeyhole, Mail } from 'lucide-react'
import { supabase } from '../../lib/supabase'

export function LoginPage({ configurationMissing = false }: { configurationMissing?: boolean }) {
  const [email,setEmail] = useState(''); const [password,setPassword] = useState(''); const [error,setError] = useState(''); const [busy,setBusy] = useState(false); const navigate = useNavigate()
  const submit = async (event: FormEvent) => { event.preventDefault(); if (!supabase) return; setBusy(true); setError(''); const {error} = await supabase.auth.signInWithPassword({email,password}); setBusy(false); if (error) setError(error.message); else navigate('/app') }
  return <AuthLayout title="Karibu tena" subtitle="Ingia kwenye Business OS kusimamia shughuli za biashara yako.">
    {configurationMissing && <div className="notice warning"><strong>Supabase haijaunganishwa.</strong><br/>Jaza VITE_SUPABASE_URL na VITE_SUPABASE_ANON_KEY kwenye faili la .env.local, kisha anzisha upya server.</div>}
    <form className="form-stack" onSubmit={submit}>
      <label className="field"><span>Barua pepe</span><div className="input-wrap"><Mail size={17}/><input type="email" required value={email} onChange={e=>setEmail(e.target.value)} placeholder="jina@kampuni.co.tz"/></div></label>
      <label className="field"><span>Nenosiri</span><div className="input-wrap"><LockKeyhole size={17}/><input type="password" required value={password} onChange={e=>setPassword(e.target.value)} placeholder="Weka nenosiri"/></div></label>
      {error && <div className="notice error">{error}</div>}
      <button className="btn btn-primary btn-full" disabled={busy || configurationMissing}>{busy ? 'Inaingia...' : 'Ingia kwenye mfumo'} <ArrowRight size={17}/></button>
    </form>
    <p className="auth-foot"><Link to="/reset-password">Umesahau nenosiri?</Link></p><p className="auth-foot">Huna akaunti? <Link to="/signup">Fungua akaunti</Link></p>
  </AuthLayout>
}
export function AuthLayout({ title, subtitle, children }: { title:string; subtitle:string; children:ReactNode }) { return <main className="auth-page"><section className="auth-aside"><div className="brand brand-light"><span className="brand-mark"><Building2/></span><span>Business<span className="brand-accent">OS</span></span></div><div className="aside-copy"><span className="eyebrow">BUSINESS AI MANAGEMENT</span><h1>Biashara yako.<br/><em>Udhibiti wako.</em></h1><p>Unganisha timu, maduka na maghala yako kwenye mfumo mmoja wa kisasa.</p></div><div className="aside-bottom">Usimamizi wa biashara ulio wazi, salama na unaokua pamoja nawe.</div></section><section className="auth-main"><div className="auth-card"><div className="mobile-brand brand"><span className="brand-mark"><Building2/></span><span>Business<span className="brand-accent">OS</span></span></div><div className="auth-heading"><span className="eyebrow">WORKSPACE ACCESS</span><h2>{title}</h2><p>{subtitle}</p></div>{children}<div className="auth-legal">© 2026 Business OS · Mfumo wa usimamizi wa biashara</div></div></section></main> }

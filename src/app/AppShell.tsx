import { useEffect, useState } from 'react'
import { NavLink, Outlet, useNavigate } from 'react-router-dom'
import { Activity, Bell, Building2, ChevronDown, Command, LayoutDashboard, LogOut, Menu, Moon, Package, Settings2, ShieldCheck, Store, Users, Warehouse, X } from 'lucide-react'
import { useAuth } from '../modules/auth/AuthContext'
import { initials } from '../lib/format'

const links = [
 {to:'/app',label:'Muhtasari',icon:LayoutDashboard,end:true,permission:'dashboard.view'},
 {to:'/app/organization',label:'Taarifa za biashara',icon:Building2,permission:'organization.manage'},
 {to:'/app/team',label:'Timu na watumiaji',icon:Users,permission:'members.view'},
 {to:'/app/stores',label:'Maduka',icon:Store,permission:'stores.view'},
 {to:'/app/warehouses',label:'Maghala',icon:Warehouse,permission:'warehouses.view'},
]
export function AppShell(){
 const {user,profile,activeMembership,signOut,can}=useAuth(); const [mobileOpen,setMobileOpen]=useState(false); const [dark,setDark]=useState(false); const navigate=useNavigate()
 useEffect(()=>{document.documentElement.dataset.theme=dark?'dark':'light'},[dark])
 const logout=async()=>{await signOut();navigate('/login')}
 const org=activeMembership?.organizations
 return <div className="app-frame">
  {mobileOpen&&<button className="mobile-scrim" aria-label="Funga menyu" onClick={()=>setMobileOpen(false)}/>}
  <aside className={`sidebar ${mobileOpen?'sidebar-open':''}`}>
   <div className="sidebar-brand"><div className="brand"><span className="brand-mark"><Building2/></span><span>Business<span className="brand-accent">OS</span></span></div><button className="icon-btn mobile-close" onClick={()=>setMobileOpen(false)}><X/></button></div>
   <div className="workspace-switch"><div className="workspace-icon">{org?.name?.slice(0,1).toUpperCase()||'B'}</div><div className="workspace-info"><strong>{org?.name||'Biashara yangu'}</strong><span>{activeMembership?.role||'Workspace'}</span></div><ChevronDown size={15}/></div>
   <div className="nav-caption">WORKSPACE</div>
   <nav className="side-nav">{links.filter(link=>can(link.permission as Parameters<typeof can>[0])).map(({to,label,icon:Icon,end})=><NavLink key={to} to={to} end={end} onClick={()=>setMobileOpen(false)} className={({isActive})=>`nav-link ${isActive?'nav-active':''}`}><Icon size={18}/><span>{label}</span></NavLink>)}</nav>
   <div className="nav-caption nav-caption-spaced">USIMAMIZI</div>
   <div className="side-nav"><button className="nav-link nav-disabled" title="Inakuja kwenye awamu inayofuata"><Package size={18}/><span>Bidhaa na hesabu</span><span className="soon-tag">Phase 2</span></button><button className="nav-link nav-disabled" title="Inakuja kwenye awamu inayofuata"><ShieldCheck size={18}/><span>Usalama na ruhusa</span></button><button className="nav-link nav-disabled" title="Inakuja kwenye awamu inayofuata"><Activity size={18}/><span>Historia ya matukio</span></button></div>
   <div className="sidebar-bottom"><div className="help-card"><div className="help-icon"><Command size={17}/></div><strong>Business OS</strong><p>Msingi wa usimamizi wa biashara yako.</p><span className="version-pill">PHASE 1 · FOUNDATION</span></div><button className="nav-link" onClick={()=>navigate('/app/organization')}><Settings2 size={18}/><span>Mipangilio</span></button></div>
  </aside>
  <main className="main-area"><header className="topbar"><div className="topbar-left"><button className="icon-btn menu-toggle" onClick={()=>setMobileOpen(true)}><Menu/></button><div className="breadcrumb">Workspace <span>/</span> <strong>{org?.name||'Muhtasari'}</strong></div></div><div className="topbar-actions"><button className="icon-btn" onClick={()=>setDark(!dark)} title="Badili mwonekano"><Moon size={18}/></button><button className="icon-btn notification-btn" title="Hakuna arifa mpya"><Bell size={18}/></button><div className="profile-menu"><div className="avatar">{initials(profile?.full_name||user?.email)}</div><div className="profile-copy"><strong>{profile?.full_name||user?.email?.split('@')[0]}</strong><span>{activeMembership?.role||'Mwanachama'}</span></div><button className="icon-btn" onClick={logout} title="Toka"><LogOut size={17}/></button></div></div></header><div className="page-content"><Outlet/></div><footer className="app-footer"><span>Business OS · Business AI Management System</span><span>Awamu ya 1: Foundation</span></footer></main>
 </div>
}

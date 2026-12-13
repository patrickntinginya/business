import { useEffect, useState } from 'react'
import { Navigate, Route, Routes } from 'react-router-dom'
import type { Session } from '@supabase/supabase-js'
import { supabase } from '../lib/supabase'
import { AuthProvider } from '../modules/auth/AuthContext'
import { LoginPage } from '../modules/auth/LoginPage'
import { SignupPage } from '../modules/auth/SignupPage'
import { ResetPasswordPage } from '../modules/auth/ResetPasswordPage'
import { AppShell } from './AppShell'
import { DashboardPage } from '../modules/dashboard/DashboardPage'
import { OrganizationPage } from '../modules/organization/OrganizationPage'
import { StoresPage } from '../modules/stores/StoresPage'
import { WarehousesPage } from '../modules/warehouses/WarehousesPage'
import { MembersPage } from '../modules/members/MembersPage'
import { SetupPage } from '../modules/organization/SetupPage'

function SessionGate() {
  const [session, setSession] = useState<Session | null>(null)
  const [loading, setLoading] = useState(true)
  useEffect(() => {
    if (!supabase) { setLoading(false); return }
    supabase.auth.getSession().then(({ data }) => { setSession(data.session); setLoading(false) })
    const { data: listener } = supabase.auth.onAuthStateChange((_event, next) => setSession(next))
    return () => listener.subscription.unsubscribe()
  }, [])
  if (loading) return <div className="screen-center"><div className="spinner"/><span>Inapakia mfumo...</span></div>
  if (!supabase) return <LoginPage configurationMissing />
  return <AuthProvider initialSession={session}>
    <Routes>
      <Route path="/login" element={session ? <Navigate to="/app" replace/> : <LoginPage/>}/>
      <Route path="/signup" element={session ? <Navigate to="/app" replace/> : <SignupPage/>}/>
      <Route path="/reset-password" element={<ResetPasswordPage/>}/>
      <Route path="/" element={<Navigate to={session ? '/app' : '/login'} replace/>}/>
      <Route path="/app" element={session ? <AppShell/> : <Navigate to="/login" replace/>}>
        <Route index element={<DashboardPage/>}/>
        <Route path="setup" element={<SetupPage/>}/>
        <Route path="organization" element={<OrganizationPage/>}/>
        <Route path="stores" element={<StoresPage/>}/>
        <Route path="warehouses" element={<WarehousesPage/>}/>
        <Route path="team" element={<MembersPage/>}/>
      </Route>
      <Route path="*" element={<Navigate to="/" replace/>}/>
    </Routes>
  </AuthProvider>
}
export default function App() { return <SessionGate/> }

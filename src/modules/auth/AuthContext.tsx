import { createContext, useContext, useEffect, useMemo, useState } from 'react'
import type { ReactNode } from 'react'
import type { Session, User } from '@supabase/supabase-js'
import { supabase } from '../../lib/supabase'
import type { Membership, Profile } from '../../lib/types'

type Permission = 'dashboard.view'|'organization.manage'|'members.view'|'members.invite'|'members.manage'|'stores.view'|'stores.create'|'stores.update'|'stores.delete'|'warehouses.view'|'warehouses.create'|'warehouses.update'|'warehouses.delete'|'audit.view'|'settings.manage'
type AuthValue = { user: User | null; profile: Profile | null; memberships: Membership[]; activeMembership: Membership | null; loading: boolean; can: (permission: Permission) => boolean; refresh: () => Promise<void>; signOut: () => Promise<void> }
const AuthContext = createContext<AuthValue | null>(null)
export function AuthProvider({ initialSession, children }: { initialSession: Session | null; children: ReactNode }) {
  const [user, setUser] = useState<User | null>(initialSession?.user ?? null)
  const [profile, setProfile] = useState<Profile | null>(null)
  const [memberships, setMemberships] = useState<Membership[]>([])
  const [loading, setLoading] = useState(true)
  const refresh = async () => {
    if (!supabase || !user) { setProfile(null); setMemberships([]); setLoading(false); return }
    setLoading(true)
    const [p, m] = await Promise.all([
      supabase.from('profiles').select('id,full_name,phone,avatar_url').eq('id', user.id).maybeSingle(),
      supabase.from('organization_members').select('id,organization_id,user_id,role,status,organizations(id,name,business_type,country,default_currency,timezone,status)').eq('user_id', user.id).eq('status','active'),
    ])
    setProfile(p.data as Profile | null)
    setMemberships((m.data ?? []) as unknown as Membership[])
    setLoading(false)
  }
  useEffect(() => { void refresh() }, [user?.id])
  useEffect(() => {
    if (!supabase) return
    const { data } = supabase.auth.onAuthStateChange((_event, session) => setUser(session?.user ?? null))
    return () => data.subscription.unsubscribe()
  }, [])
  const activeMembership = memberships[0] ?? null
  const can = (permission: Permission) => {
    const role = activeMembership?.role
    if (role === 'owner') return true
    const matrix: Record<string, Permission[]> = {
      admin: ['dashboard.view','members.view','members.invite','members.manage','stores.view','stores.create','stores.update','stores.delete','warehouses.view','warehouses.create','warehouses.update','warehouses.delete','audit.view','settings.manage'],
      manager: ['dashboard.view','members.view','stores.view','stores.create','stores.update','warehouses.view','warehouses.create','warehouses.update'],
      sales: ['dashboard.view','stores.view','warehouses.view'],
      store_keeper: ['dashboard.view','stores.view','warehouses.view','warehouses.update'],
      accountant: ['dashboard.view','stores.view','warehouses.view','audit.view'],
    }
    return matrix[role ?? '']?.includes(permission) ?? false
  }
  const value = useMemo<AuthValue>(() => ({ user, profile, memberships, activeMembership, loading, can, refresh, signOut: async () => { if (supabase) await supabase.auth.signOut() } }), [user, profile, memberships, loading])
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}
export function useAuth() { const value = useContext(AuthContext); if (!value) throw new Error('useAuth must be used within AuthProvider'); return value }

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'
import { corsHeaders } from '../_shared/cors.ts'

const allowedRoles = new Set(['admin', 'manager', 'sales', 'store_keeper', 'accountant', 'customer'])
Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })
  if (req.method !== 'POST') return Response.json({ error: 'Method not allowed' }, { status: 405, headers: corsHeaders })
  try {
    const authorization = req.headers.get('Authorization')
    if (!authorization) return Response.json({ error: 'Authentication required' }, { status: 401, headers: corsHeaders })
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const userClient = createClient(supabaseUrl, anonKey, { global: { headers: { Authorization: authorization } } })
    const adminClient = createClient(supabaseUrl, serviceKey, { auth: { autoRefreshToken: false, persistSession: false } })
    const { data: { user }, error: userError } = await userClient.auth.getUser()
    if (userError || !user) return Response.json({ error: 'Invalid session' }, { status: 401, headers: corsHeaders })
    const body = await req.json()
    const organizationId = String(body.organization_id || '')
    const email = String(body.email || '').trim().toLowerCase()
    const role = String(body.role || '')
    if (!organizationId || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || !allowedRoles.has(role)) {
      return Response.json({ error: 'Taarifa za mwaliko si sahihi.' }, { status: 400, headers: corsHeaders })
    }
    const { data: membership } = await adminClient.from('organization_members').select('role,status').eq('organization_id', organizationId).eq('user_id', user.id).eq('status', 'active').maybeSingle()
    if (!membership || !['owner', 'admin'].includes(membership.role)) return Response.json({ error: 'Huna ruhusa ya kualika wanachama.' }, { status: 403, headers: corsHeaders })
    const redirectTo = Deno.env.get('INVITE_REDIRECT_URL')
    const { data: invited, error: inviteError } = await adminClient.auth.admin.inviteUserByEmail(email, redirectTo ? { redirectTo } : undefined)
    if (inviteError) return Response.json({ error: inviteError.message }, { status: 400, headers: corsHeaders })
    const { error: memberError } = await adminClient.from('organization_members').upsert({ organization_id: organizationId, user_id: invited.user.id, role, status: 'active', joined_at: new Date().toISOString() }, { onConflict: 'organization_id,user_id' })
    if (memberError) return Response.json({ error: 'Mwaliko umetumwa lakini usajili wa membership umeshindikana. Wasiliana na admin.' }, { status: 500, headers: corsHeaders })
    await adminClient.from('audit_logs').insert({ organization_id: organizationId, actor_user_id: user.id, action: 'member.invited', resource_type: 'organization_member', resource_id: invited.user.id, new_values: { email, role } })
    return Response.json({ success: true }, { headers: corsHeaders })
  } catch (_error) {
    return Response.json({ error: 'Hitilafu ya ndani. Jaribu tena baadaye.' }, { status: 500, headers: corsHeaders })
  }
})

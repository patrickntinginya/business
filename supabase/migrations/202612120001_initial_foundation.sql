-- Business AI Management System: Phase 1 foundation
create extension if not exists pgcrypto;

create type public.member_role as enum ('owner','super_admin','admin','manager','sales','store_keeper','accountant','customer');
create type public.member_status as enum ('active','invited','suspended');
create type public.record_status as enum ('active','inactive');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  phone text,
  avatar_url text,
  preferred_language text not null default 'sw' check (preferred_language in ('sw','en')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) between 2 and 140),
  legal_name text,
  business_type text,
  registration_number text,
  email text,
  phone text,
  country text not null default 'Tanzania',
  region text,
  city text,
  address text,
  logo_url text,
  default_currency char(3) not null default 'TZS',
  timezone text not null default 'Africa/Dar_es_Salaam',
  status public.record_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.organization_members (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.member_role not null default 'customer',
  status public.member_status not null default 'active',
  joined_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, user_id)
);

create table public.stores (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  store_code text not null,
  name text not null,
  description text,
  phone text,
  email text,
  country text not null default 'Tanzania',
  region text,
  city text,
  physical_address text,
  manager_id uuid references public.organization_members(id) on delete set null,
  status public.record_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, store_code),
  unique (id, organization_id)
);

create table public.warehouses (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  store_id uuid,
  warehouse_code text not null,
  name text not null,
  description text,
  physical_address text,
  manager_id uuid references public.organization_members(id) on delete set null,
  status public.record_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, warehouse_code),
  foreign key (store_id, organization_id) references public.stores(id, organization_id) on delete set null (store_id)
);

create table public.permissions (
  id uuid primary key default gen_random_uuid(),
  permission_key text not null unique,
  description text not null
);

create table public.role_permissions (
  role public.member_role not null,
  permission_id uuid not null references public.permissions(id) on delete cascade,
  primary key (role, permission_id)
);

create table public.organization_invitations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  email text not null,
  role public.member_role not null check (role <> 'owner' and role <> 'super_admin'),
  invitation_token_hash text not null unique,
  invited_by uuid not null references auth.users(id),
  expires_at timestamptz not null,
  accepted_at timestamptz,
  status public.member_status not null default 'invited',
  created_at timestamptz not null default now()
);

create table public.organization_settings (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  setting_key text not null,
  setting_value jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, setting_key)
);

create table public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  actor_user_id uuid references auth.users(id) on delete set null,
  action text not null,
  resource_type text not null,
  resource_id uuid,
  old_values jsonb,
  new_values jsonb,
  user_agent text,
  created_at timestamptz not null default now()
);

create index idx_members_user on public.organization_members(user_id, status);
create index idx_members_org on public.organization_members(organization_id, role, status);
create index idx_stores_org on public.stores(organization_id, status);
create index idx_warehouses_org on public.warehouses(organization_id, status);
create index idx_audit_org_created on public.audit_logs(organization_id, created_at desc);
create index idx_invites_org_email on public.organization_invitations(organization_id, lower(email));

create or replace function public.set_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin new.updated_at = now(); return new; end;
$$;

create trigger profiles_updated_at before update on public.profiles for each row execute function public.set_updated_at();
create trigger organizations_updated_at before update on public.organizations for each row execute function public.set_updated_at();
create trigger members_updated_at before update on public.organization_members for each row execute function public.set_updated_at();
create trigger stores_updated_at before update on public.stores for each row execute function public.set_updated_at();
create trigger warehouses_updated_at before update on public.warehouses for each row execute function public.set_updated_at();
create trigger settings_updated_at before update on public.organization_settings for each row execute function public.set_updated_at();

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', ''))
  on conflict (id) do nothing;
  return new;
end;
$$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

create or replace function public.is_org_member(p_org uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.organization_members m
    where m.organization_id = p_org and m.user_id = (select auth.uid()) and m.status = 'active'
  );
$$;

create or replace function public.has_org_permission(p_org uuid, p_permission text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from public.organization_members m
    join public.role_permissions rp on rp.role = m.role
    join public.permissions p on p.id = rp.permission_id
    where m.organization_id = p_org
      and m.user_id = (select auth.uid())
      and m.status = 'active'
      and p.permission_key = p_permission
  );
$$;

create or replace function public.can_view_profile(p_user uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select p_user = (select auth.uid()) or exists (
    select 1 from public.organization_members target
    join public.organization_members viewer on viewer.organization_id = target.organization_id
    where target.user_id = p_user and target.status = 'active'
      and viewer.user_id = (select auth.uid()) and viewer.status = 'active'
  );
$$;

-- Create the first organization and owner membership atomically for the signed-in user.
create or replace function public.create_organization(
  p_name text,
  p_business_type text default null,
  p_country text default 'Tanzania',
  p_currency text default 'TZS',
  p_timezone text default 'Africa/Dar_es_Salaam'
)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_org_id uuid;
begin
  if (select auth.uid()) is null then raise exception 'Authentication required'; end if;
  if char_length(trim(coalesce(p_name,''))) < 2 then raise exception 'Organization name is required'; end if;
  insert into public.organizations(name, business_type, country, default_currency, timezone)
  values (trim(p_name), p_business_type, coalesce(p_country,'Tanzania'), coalesce(p_currency,'TZS'), coalesce(p_timezone,'Africa/Dar_es_Salaam'))
  returning id into v_org_id;
  insert into public.organization_members(organization_id, user_id, role, status, joined_at)
  values (v_org_id, (select auth.uid()), 'owner', 'active', now());
  insert into public.audit_logs(organization_id, actor_user_id, action, resource_type, resource_id, new_values)
  values (v_org_id, (select auth.uid()), 'organization.created', 'organization', v_org_id, jsonb_build_object('name',trim(p_name)));
  return v_org_id;
end;
$$;

-- Controlled role changes. Owners can manage all non-owner roles; only owners can transfer ownership.
create or replace function public.update_member_role(p_member_id uuid, p_new_role public.member_role)
returns void language plpgsql security definer set search_path = '' as $$
declare v_org uuid; v_old_role public.member_role; v_actor_role public.member_role;
begin
  select organization_id, role into v_org, v_old_role from public.organization_members where id = p_member_id and status <> 'suspended';
  if v_org is null then raise exception 'Membership not found'; end if;
  select role into v_actor_role from public.organization_members where organization_id = v_org and user_id = (select auth.uid()) and status = 'active';
  if v_actor_role is null or v_actor_role not in ('owner','admin') then raise exception 'Not authorized'; end if;
  if p_new_role = 'super_admin' then raise exception 'super_admin cannot be assigned here'; end if;
  if (v_old_role = 'owner' or p_new_role = 'owner') and v_actor_role <> 'owner' then raise exception 'Only an owner can change ownership'; end if;
  if v_old_role = 'owner' and p_new_role <> 'owner' and (select count(*) from public.organization_members where organization_id = v_org and role = 'owner' and status = 'active') <= 1 then raise exception 'Organization must retain at least one active owner'; end if;
  update public.organization_members set role = p_new_role where id = p_member_id;
  insert into public.audit_logs(organization_id, actor_user_id, action, resource_type, resource_id, old_values, new_values)
  values (v_org, (select auth.uid()), 'member.role_updated', 'organization_member', p_member_id, jsonb_build_object('role',v_old_role), jsonb_build_object('role',p_new_role));
end;
$$;

-- Seed permission catalog.
insert into public.permissions(permission_key, description) values
('dashboard.view','View organization dashboard'),('organization.manage','Manage organization profile and settings'),
('members.view','View organization members'),('members.invite','Invite team members'),('members.manage','Manage team membership'),
('stores.view','View stores'),('stores.create','Create stores'),('stores.update','Update stores'),('stores.delete','Delete stores'),
('warehouses.view','View warehouses'),('warehouses.create','Create warehouses'),('warehouses.update','Update warehouses'),('warehouses.delete','Delete warehouses'),
('audit.view','View audit history'),('settings.manage','Manage organization settings')
on conflict (permission_key) do nothing;

-- Permission matrix: owner/admin broad; operational roles are deliberately limited.
insert into public.role_permissions(role, permission_id)
select 'owner'::public.member_role, id from public.permissions on conflict do nothing;
insert into public.role_permissions(role, permission_id)
select 'admin'::public.member_role, id from public.permissions where permission_key <> 'organization.manage' on conflict do nothing;
insert into public.role_permissions(role, permission_id)
select 'manager'::public.member_role, id from public.permissions where permission_key in ('dashboard.view','members.view','stores.view','stores.create','stores.update','warehouses.view','warehouses.create','warehouses.update') on conflict do nothing;
insert into public.role_permissions(role, permission_id)
select 'sales'::public.member_role, id from public.permissions where permission_key in ('dashboard.view','stores.view','warehouses.view') on conflict do nothing;
insert into public.role_permissions(role, permission_id)
select 'store_keeper'::public.member_role, id from public.permissions where permission_key in ('dashboard.view','stores.view','warehouses.view','warehouses.update') on conflict do nothing;
insert into public.role_permissions(role, permission_id)
select 'accountant'::public.member_role, id from public.permissions where permission_key in ('dashboard.view','stores.view','warehouses.view','audit.view') on conflict do nothing;

-- Enable RLS on every exposed table.
alter table public.profiles enable row level security;
alter table public.organizations enable row level security;
alter table public.organization_members enable row level security;
alter table public.stores enable row level security;
alter table public.warehouses enable row level security;
alter table public.permissions enable row level security;
alter table public.role_permissions enable row level security;
alter table public.organization_invitations enable row level security;
alter table public.organization_settings enable row level security;
alter table public.audit_logs enable row level security;

create policy "Users read profiles in shared organizations" on public.profiles for select to authenticated using (public.can_view_profile(id));
create policy "Users update own profile" on public.profiles for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy "Members read organizations" on public.organizations for select to authenticated using (public.is_org_member(id));
create policy "Authorized admins update organizations" on public.organizations for update to authenticated using (public.has_org_permission(id,'organization.manage')) with check (public.has_org_permission(id,'organization.manage'));
create policy "Members read memberships" on public.organization_members for select to authenticated using (public.is_org_member(organization_id));
create policy "Admins add memberships" on public.organization_members for insert to authenticated with check (public.has_org_permission(organization_id,'members.manage') and role <> 'owner' and role <> 'super_admin');
create policy "Admins update memberships" on public.organization_members for update to authenticated using (public.has_org_permission(organization_id,'members.manage') and role <> 'owner') with check (public.has_org_permission(organization_id,'members.manage') and role <> 'owner' and role <> 'super_admin');
create policy "Admins remove memberships" on public.organization_members for delete to authenticated using (public.has_org_permission(organization_id,'members.manage') and role <> 'owner');
create policy "Permission catalog readable" on public.permissions for select to authenticated using (true);
create policy "Role permissions readable" on public.role_permissions for select to authenticated using (true);
create policy "Members read stores" on public.stores for select to authenticated using (public.has_org_permission(organization_id,'stores.view'));
create policy "Authorized create stores" on public.stores for insert to authenticated with check (public.has_org_permission(organization_id,'stores.create'));
create policy "Authorized update stores" on public.stores for update to authenticated using (public.has_org_permission(organization_id,'stores.update')) with check (public.has_org_permission(organization_id,'stores.update'));
create policy "Authorized delete stores" on public.stores for delete to authenticated using (public.has_org_permission(organization_id,'stores.delete'));
create policy "Members read warehouses" on public.warehouses for select to authenticated using (public.has_org_permission(organization_id,'warehouses.view'));
create policy "Authorized create warehouses" on public.warehouses for insert to authenticated with check (public.has_org_permission(organization_id,'warehouses.create'));
create policy "Authorized update warehouses" on public.warehouses for update to authenticated using (public.has_org_permission(organization_id,'warehouses.update')) with check (public.has_org_permission(organization_id,'warehouses.update'));
create policy "Authorized delete warehouses" on public.warehouses for delete to authenticated using (public.has_org_permission(organization_id,'warehouses.delete'));
create policy "Members read own org settings" on public.organization_settings for select to authenticated using (public.is_org_member(organization_id));
create policy "Admins manage org settings" on public.organization_settings for all to authenticated using (public.has_org_permission(organization_id,'settings.manage')) with check (public.has_org_permission(organization_id,'settings.manage'));
create policy "Admins read invitations" on public.organization_invitations for select to authenticated using (public.has_org_permission(organization_id,'members.view'));
create policy "Admins read audit logs" on public.audit_logs for select to authenticated using (public.has_org_permission(organization_id,'audit.view'));
-- Audit rows are intentionally insertable only by trusted database functions in later modules; no client UPDATE/DELETE policy.

revoke all on function public.is_org_member(uuid) from public;
revoke all on function public.has_org_permission(uuid,text) from public;
revoke all on function public.can_view_profile(uuid) from public;
revoke all on function public.create_organization(text,text,text,text,text) from public;
revoke all on function public.update_member_role(uuid,public.member_role) from public;
grant execute on function public.is_org_member(uuid) to authenticated;
grant execute on function public.has_org_permission(uuid,text) to authenticated;
grant execute on function public.can_view_profile(uuid) to authenticated;
grant execute on function public.create_organization(text,text,text,text,text) to authenticated;
grant execute on function public.update_member_role(uuid,public.member_role) to authenticated;


-- Centralized append-only audit trail for important administrative changes.
create or replace function public.capture_audit_event()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_row jsonb; v_old jsonb; v_org uuid; v_id uuid;
begin
  if tg_op = 'DELETE' then v_row := to_jsonb(old); v_old := to_jsonb(old);
  elsif tg_op = 'UPDATE' then v_row := to_jsonb(new); v_old := to_jsonb(old);
  else v_row := to_jsonb(new); end if;
  v_org := nullif(v_row->>'organization_id','')::uuid;
  if v_org is null and tg_table_name = 'organizations' then v_org := (v_row->>'id')::uuid; end if;
  v_id := nullif(v_row->>'id','')::uuid;
  if v_org is not null then
    insert into public.audit_logs(organization_id, actor_user_id, action, resource_type, resource_id, old_values, new_values)
    values (v_org, (select auth.uid()), lower(tg_table_name)||'.'||lower(tg_op), tg_table_name, v_id,
      case when tg_op in ('UPDATE','DELETE') then v_old else null end,
      case when tg_op in ('INSERT','UPDATE') then v_row else null end);
  end if;
  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;
create trigger audit_organization_changes after update on public.organizations for each row execute function public.capture_audit_event();
create trigger audit_member_changes after insert or update or delete on public.organization_members for each row execute function public.capture_audit_event();
create trigger audit_store_changes after insert or update or delete on public.stores for each row execute function public.capture_audit_event();
create trigger audit_warehouse_changes after insert or update or delete on public.warehouses for each row execute function public.capture_audit_event();

-- Private storage bucket for logos and organization-owned files.
insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values ('organization-assets','organization-assets',false,5242880,array['image/png','image/jpeg','image/webp','image/svg+xml'])
on conflict (id) do nothing;
create policy "Organization members read own assets" on storage.objects for select to authenticated
using (bucket_id = 'organization-assets' and public.is_org_member((storage.foldername(name))[1]::uuid));
create policy "Organization admins upload own assets" on storage.objects for insert to authenticated
with check (bucket_id = 'organization-assets' and public.has_org_permission((storage.foldername(name))[1]::uuid,'organization.manage'));
create policy "Organization admins update own assets" on storage.objects for update to authenticated
using (bucket_id = 'organization-assets' and public.has_org_permission((storage.foldername(name))[1]::uuid,'organization.manage'))
with check (bucket_id = 'organization-assets' and public.has_org_permission((storage.foldername(name))[1]::uuid,'organization.manage'));
create policy "Organization admins delete own assets" on storage.objects for delete to authenticated
using (bucket_id = 'organization-assets' and public.has_org_permission((storage.foldername(name))[1]::uuid,'organization.manage'));

-- Explicit grants; RLS remains the actual access-control boundary.
grant usage on schema public to authenticated;
grant select, update on public.profiles to authenticated;
grant select, update on public.organizations to authenticated;
grant select, insert, update, delete on public.organization_members to authenticated;
grant select, insert, update, delete on public.stores to authenticated;
grant select, insert, update, delete on public.warehouses to authenticated;
grant select on public.permissions, public.role_permissions to authenticated;
grant select on public.organization_invitations, public.audit_logs to authenticated;
grant select, insert, update, delete on public.organization_settings to authenticated;

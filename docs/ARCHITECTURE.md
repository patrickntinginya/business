# Architecture — Phase 1

## Runtime
- React + Vite + TypeScript SPA.
- Supabase Auth for identity and sessions.
- PostgreSQL as the source of truth.
- RLS as the tenant isolation boundary.
- Supabase Edge Functions for privileged operations (currently invitations).

## Tenant model
`organizations` is the tenant root. Organization-owned tables include `organization_id`. A user can have memberships in multiple organizations. The initial UI selects the first active membership; an organization switcher is a follow-up UX improvement.

## Authorization
- Roles are stored in `organization_members`.
- Fine-grained permissions are represented by `permissions` and `role_permissions`.
- `is_org_member` and `has_org_permission` are SECURITY DEFINER predicates with an empty search_path.
- `create_organization` atomically creates the tenant and its first owner.
- `update_member_role` enforces owner protection and blocks client-side super_admin assignment.
- Sensitive invitations run in an Edge Function and use the service role only server-side.

## Audit
Database triggers append organization, membership, store and warehouse changes to `audit_logs`. The client has read-only access to audit logs.

## Storage
Private `organization-assets` bucket. Object names must be prefixed with the organization UUID, for example `<organization-uuid>/logo.webp`.

## Future extension points
Sales, product, inventory, orders, POS, AI, CCTV, GPS and delivery modules should be added as isolated feature modules and tenant-owned tables. Do not bypass RLS for convenience.

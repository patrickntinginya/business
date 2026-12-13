# Business AI Management System

Phase 1 foundation for a multi-store, multi-warehouse business platform.

## Requirements
- Node.js 20.19+ (Node 22 recommended)
- npm 10+
- A Supabase project
- Supabase CLI for migrations and Edge Functions

## Local setup

```bash
npm install
cp .env.example .env.local
```

Set these values in `.env.local`:

```env
VITE_SUPABASE_URL=https://YOUR_PROJECT.supabase.co
VITE_SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_OR_PUBLISHABLE_KEY
```

Run the database migration against a fresh Supabase project:

```bash
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
```

Deploy the invitation function:

```bash
supabase functions deploy invite-member
supabase secrets set APP_ORIGIN=https://YOUR_APP_DOMAIN
supabase secrets set INVITE_REDIRECT_URL=https://YOUR_APP_DOMAIN/login
```

Supabase provides `SUPABASE_URL`, `SUPABASE_ANON_KEY` and `SUPABASE_SERVICE_ROLE_KEY` to Edge Functions. Never copy the service role key into the frontend.

Configure Supabase Authentication:
- Enable email confirmations.
- Set Site URL and allowed redirect URLs.
- Configure a production SMTP provider for reliable invitations and password resets.

Start the app:

```bash
npm run dev
```

Build and checks:

```bash
npm run build
npm run lint
npm test
```

## Phase 1 modules
- Sign up and login.
- Organization creation and owner membership.
- Organization profile settings.
- Team membership list, role changes and Edge Function invitation.
- Store and warehouse CRUD/status management.
- Live dashboard counts.
- Database audit triggers.
- Tenant-scoped RLS policies.

## Important
This repository is the application source. A live Supabase backend is not included. You must connect your own Supabase project and apply migrations before real accounts and data can work.

# Security notes

- Only the Supabase URL and anon/publishable key belong in browser environment variables.
- Never put `service_role` in a VITE_ variable, frontend bundle, Git repository or client-side code.
- Enable email confirmation and configure SMTP before production invitations.
- Configure Supabase Auth redirect URLs to exact production origins.
- Apply migrations to a fresh Supabase project and run tenant-isolation tests before production.
- The current invitation function creates an invited Auth user and then an active organization membership; adjust the invitation acceptance lifecycle before using it for a production workforce if access must be withheld until the invite is accepted.
- The current client displays the first active organization membership. Add an explicit organization switcher before supporting frequent multi-organization users.
- Review Supabase advisor/security warnings after applying migrations.

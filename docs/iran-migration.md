# Iran-hosted migration status and deployment scaffold

This branch prepares the container/host layer and a PostgreSQL schema for migrating the live Supabase-backed app to a server in Iran. It intentionally does not change the production app or the `main` branch.

## Important implementation work still required before this scaffold is deployable
- Replace Supabase Auth/session APIs in `app/page.tsx` with server-backed authentication (secure password hashing, httpOnly session cookies, CSRF protection, login/signup/logout, password reset and account verification flows).
- Replace Supabase browser data access with authenticated Next.js route handlers/server actions. Never expose a database credential or privileged service key to browser code.
- Implement guest read-only university board access and the shared deadline synchronization behavior currently enforced by Supabase RLS/triggers.
- Port the scheduled `send-reminders` Edge Function to a protected Node worker/cron job. Keep idempotency and retry behavior; don't rely on an open browser tab for push reminders.
- Write and validate export/import scripts for users, tasks, subscriptions, periodic reminders, push logs and sent-reminder markers. Supabase Auth password hashes aren't assumed exportable; plan a safe password-reset/re-enrollment flow while preserving user UUIDs where possible.
- Test migration against a copy first, compare row counts, run end-to-end auth/task/push tests, then schedule cutover. Keep Supabase live and rollback-ready until verified.

## Current database source
Supabase project: `deadline-manager` (ref `txodpjyvhxlihuydszje`, region `ap-northeast-2`). Tables observed: tasks, push_subscriptions, push_delivery_log, sent_push_reminders, periodic_reminders. Preserve the shared university guest owner UUID used by the current app: `4b6ecd57-26b8-464f-bd24-dcda12ce4356`.

## Deploy scaffold
1. Install Docker Engine + Compose plugin on an Ubuntu VPS.
2. Copy `deploy/iran/.env.example` to `deploy/iran/.env`, replace every placeholder with strong secrets, and never commit the real file.
3. From repository root, run `docker compose -f deploy/iran/docker-compose.yml up -d --build`.
4. Put Nginx/Caddy in front of localhost:3000 for HTTPS; keep PostgreSQL private (Compose binds it to loopback only).
5. Add automated encrypted off-server backups and test restore before production data is imported.

This scaffold is infrastructure only; the app still depends on Supabase until the application/auth/data layer is migrated and deployed.

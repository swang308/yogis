# Supabase setup

The database behind Yogis: classes, bookings, member profiles and the owner
role. Everything runs in the Supabase **SQL Editor** (Dashboard → SQL Editor →
New query → paste → Run).

## Run order (new project)

| # | File | What it does | Re-runnable? |
|---|---|---|---|
| 1 | `schema.sql` | Tables, `session_availability` view, row-level security | No (first time only) |
| 2 | `seed.sql` | Sample studios, teachers, class types | No (makes duplicates) |
| 3 | `booking.sql` | `book_session` / `cancel_booking` + capacity guard | Yes |
| 4 | `booking-rules.sql` | Studio (Toronto) time, overlap block, 2-hour cancel cutoff | Yes |
| 5 | `security-fixes.sql` | Members change bookings only through step 3–4 functions | Yes |
| 6 | `avatars.sql` | Profile picture columns + `avatars` storage bucket | Yes |
| 7 | `admin.sql` | Owner role (`admins` table, `is_admin()`), then add yourself (see bottom of file) | Yes |
| 8 | `admin-classes.sql` | Owner can cancel a class (keeps bookings); run BEFORE deploying the /admin page | Yes |
| 9 | `owner-guards.sql` | Spots can't go below bookings; classes with bookings (and class types in use) can't be deleted | Yes |
| 10 | `add-term-dec-apr.sql` | Adds a term of weekly classes; only future, only missing ones | Yes |

Existing project: run any file from the list you haven't run yet, in order.

## Keys

Project Settings → API Keys: copy the Project URL and the publishable (anon)
key into `.env` as `PUBLIC_SUPABASE_URL` and `PUBLIC_SUPABASE_ANON_KEY`, and add
the same two variables in Cloudflare Pages → Settings → Variables. Never put
the secret (service role) key in the site.

## Safety rules

- Never `delete from sessions`: deleting a class also deletes everyone's
  bookings for it. (After owner-guards.sql the API refuses this; the SQL
  Editor still can, because it runs as the database owner.)
- If you re-run `admin.sql`, run `owner-guards.sql` again after it.
- Save every change you make in the SQL Editor as a file here, and add it to
  the table above, so the repo matches the database.
- The free tier has no automatic backups: export (Database → Backups, or
  `pg_dump`) before big changes.

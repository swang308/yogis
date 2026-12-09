# Yogis — notes for Claude

Yogis is a yoga-studio demo site: Astro (static) + Supabase (Postgres, Auth, RLS)
on Cloudflare Pages. Live: https://yogis-site.pages.dev. Content is sample data.

## Working with Abby

- She is learning. Build in small steps and explain what changed and why, in simple English.
- Never invent experience, tools, or metrics. Only claim what the code does.
- Git: stage files by name. Do NOT suggest `git add -A` or `git add .`. She commits and pushes herself.
- Never ask her to paste secrets (`.env`, Supabase secret key, Google client secret, Stripe secret key).
- End each step with how to test it (`npm run dev`) and how it deploys.

## Commands

```bash
npm install
npm run dev      # http://localhost:4321
npm run build    # output in dist/
```

Deploy: push to `master`; Cloudflare Pages rebuilds automatically.

## Conventions and gotchas

- Env vars are `PUBLIC_*` and baked in at build time (see `.env.example`).
  If `PUBLIC_SUPABASE_URL` / `PUBLIC_SUPABASE_ANON_KEY` are missing, the Supabase client is null.
- Class times are stored as UTC but shown exactly as entered (wall-clock). There is no per-studio time zone yet.
- Pages that render rows with JS need `is:global` or `:global()` styles (Astro scopes CSS otherwise).
- Booking capacity is enforced in Postgres (`book_session`, `cancel_booking`, trigger in `supabase/booking.sql`). Keep it that way; don't move it to the client.
- To add classes use `supabase/add-term-dec-apr.sql` (additive). NEVER run `supabase/reschedule-oct-nov.sql`; it deletes sessions and cascades to bookings.
- After any database change, save the SQL in `supabase/` so the repo matches the database.
- Profile pictures: emoji or uploaded photo (public `avatars` bucket, own-folder write policies in `supabase/avatars.sql`). The header avatar is cached in localStorage (`yogis-avatar`) and drawn by `window.yogisRenderAvatar` (defined in `Base.astro`).
- `INTRO.md` and `docs/` are gitignored on purpose.

## Known next steps

Studio-local time zones, overlapping-booking and cancellation-cutoff rules, waitlist, class packs, Stripe (test mode first), Astro upgrade on a branch (one major version at a time).

## Booking rules
- `supabase/booking-rules.sql` (run after booking.sql): studio-time start check, overlap block (CLASS_OVERLAP), 2-hour cancel cutoff (TOO_LATE_TO_CANCEL).

# Yogis — notes for Claude

Yogis is a yoga-studio demo site: Astro (static) + Supabase (Postgres, Auth, RLS)
on Cloudflare Pages. Live: https://yogis-site.pages.dev. Content is sample data.

## Working with Abby

- She is learning. Build in small steps and explain what changed and why, in simple English.
- Never invent experience, tools, or metrics. Only claim what the code does.
- Git: stage files by name. Do NOT suggest `git add -A` or `git add .`. She commits and pushes herself.
- Never ask her to paste secrets (`.env`, Supabase secret key, Google client secret, Stripe secret key).
- End each step with how to test it (`npm run dev`) and how it deploys.

## Commands (Node >= 22.23.4, Astro 7)

```bash
npm install
npm run dev      # http://localhost:4321
npm run build    # output in dist/
```

Deploy: push to `master`; Cloudflare Pages rebuilds automatically.

## Conventions and gotchas

- Env vars are `PUBLIC_*` and baked in at build time (see `.env.example`).
  If `PUBLIC_SUPABASE_URL` / `PUBLIC_SUPABASE_ANON_KEY` are missing, the Supabase client is null.
- Class times are stored as UTC but mean Toronto wall-clock time. In the browser compare with `studioNowIso()` from `src/lib/time.js`, never `new Date()`. In SQL use `studio_now()` / `studio_wall()` (booking-rules.sql).
- Studio content (prices, studios, courses, posts, contact email, cancel cutoff hours) lives ONLY in `src/data/site.js`. Never type a price, address or email into a page.
- `cancelCutoffHours` in site.js must match `interval '2 hours'` in booking-rules.sql.
- Members cannot write to `bookings` directly (security-fixes.sql). All booking changes go through `book_session` / `cancel_booking`; put new rules there.
- Schedule fetches `session_availability` only for the shown session ids (Supabase returns at most 1,000 rows per request).
- Pages that render rows with JS need `is:global` or `:global()` styles (Astro scopes CSS otherwise).
- Booking capacity is enforced in Postgres (`book_session`, `cancel_booking`, trigger in `supabase/booking.sql`). Keep it that way; don't move it to the client.
- To add classes use `supabase/add-term-dec-apr.sql` (additive). Never delete rows from `sessions`; it cascades to bookings.
- SQL run order is in `supabase/README.md`. Add new SQL files there too.
- After any database change, save the SQL in `supabase/` so the repo matches the database.
- Profile pictures: emoji or uploaded photo (public `avatars` bucket, own-folder write policies in `supabase/avatars.sql`). The header avatar is cached in localStorage (`yogis-avatar`) and drawn by `window.yogisRenderAvatar` (defined in `Base.astro`).
- `INTRO.md` and `docs/` are gitignored on purpose.

## Known next steps

Waitlist, class packs, Stripe (test mode first), real photos, a real contact email in site.js.

## Booking rules
- `supabase/booking-rules.sql` (run after booking.sql): studio-time start check, overlap block (CLASS_OVERLAP), 2-hour cancel cutoff (TOO_LATE_TO_CANCEL).
- `supabase/admin.sql`: `admins` table + `is_admin()`; admins can insert/update/delete studios/teachers/classes/sessions, read all bookings/members, call `admin_session_roster(session_id)`. Never add an is_admin column to members (members can update their own row).
- `supabase/admin-classes.sql`: `sessions.cancelled`. Owner cancels (never deletes) classes on `/admin`; public pages filter `cancelled = false`; account shows "Cancelled by studio".
- After login/signup, `?next=` goes through `safeNext()` in `src/lib/safe-next.js` (URL parsing, same origin only). Never check redirects with a regex.
- `supabase/owner-guards.sql`: capacity can't drop below booked (CAPACITY_BELOW_BOOKED); classes with bookings and class types in use can't be deleted. admin.sql no longer creates delete policies for sessions/classes.
- Privacy/terms text must match the real rules (cancel cutoff, who sees member data). Update them when rules change.

# 🧘 Yogis

A yoga studio website with a **live, database-backed class schedule** — built
with Astro, Cloudflare Pages, and Supabase, running on **$0/month** free tiers.

**Live site → https://yogis-site.pages.dev**

<!-- Add a screenshot: save one as public/home.png and uncomment -->
<!-- ![Yogis homepage](public/home.png) -->

## Features

- **Live schedule** — classes come from a Postgres database; edit a row in the
  Supabase dashboard and the site updates on reload, no redeploy
- **Filters** — schedule filtering by teacher, location, and level, generated
  from the data itself
- Landing page, online course catalog, studio pages, beginner's guide with FAQ,
  and blog — all static, fast, and pre-rendered
- **Accounts and booking** — sign up with email or **Google**, log in, book a
  class, cancel it. Spots
  left counts down live, and capacity is enforced inside Postgres with a row
  lock, so two people racing for the last spot can't both take it
- **Homepage shows the next classes** from the same live data, and a mobile menu
  keeps navigation usable on phones
- **Profile picture** — pick an emoji or upload a photo (resized in the browser,
  stored in Supabase Storage); it shows in the header with a log out menu
- Privacy and terms pages
- Auto-deploy: every push to `master` builds and ships via Cloudflare Pages
- Database schema ready for the next phase: course purchases and Stripe
  (row-level security throughout)

## Stack

| Layer | Tech | Cost |
|---|---|---|
| Framework | [Astro](https://astro.build) — static-first, JS only where needed | free |
| Hosting + CI | Cloudflare Pages, auto-deploy from this repo | free |
| Database | Supabase (Postgres + RLS), read from the browser | free |
| Fonts / design | Fraunces + system stack, hand-rolled CSS, no framework | free |

## Project structure

```
src/
  layouts/Base.astro       # shared nav + footer
  lib/supabase.js          # database client
  pages/                   # one file = one route
    index.astro            # landing
    schedule.astro         # live schedule (fetches from Supabase)
    courses.astro          # course catalog
    studios.astro          # locations
    blog.astro             # blog index
    new-to-yogis.astro     # beginner guide + FAQ
    login.astro            # log in (email or Google)
    signup.astro           # create an account (email or Google)
    account.astro          # your bookings (session-guarded)
    privacy.astro          # privacy policy
    terms.astro            # terms of service
  components/
    GoogleButton.astro     # "Continue with Google" (Supabase OAuth)
  styles/global.css        # brand palette + shared components
supabase/
  schema.sql               # tables, view, RLS policies
  seed.sql                 # sample data
  booking.sql              # book/cancel functions + capacity guard
  avatars.sql              # profile picture columns + storage bucket and policies
  add-term-dec-apr.sql     # adds a new term of classes (additive, safe to re-run)
  reschedule-oct-nov.sql   # DESTRUCTIVE: wipes sessions and bookings, avoid
```

## Run it locally

```bash
git clone https://github.com/swang308/yogis.git && cd yogis
npm install
cp .env.example .env        # fill in your Supabase URL + publishable key
npm run dev                 # http://localhost:4321
```

**Database:** create a free [Supabase](https://supabase.com) project, run
`supabase/schema.sql` in its SQL editor, then `supabase/seed.sql` for sample
data. Keys live in Project Settings → API Keys.

## Deploy

Connect the repo to a Cloudflare Pages project (framework preset **Astro**,
build `npm run build`, output `dist`) and add two environment variables:
`PUBLIC_SUPABASE_URL` and `PUBLIC_SUPABASE_ANON_KEY`. Every push deploys.

**Google sign-in:** create an OAuth client in Google Cloud, then enable the
Google provider in Supabase (Authentication → Providers). The button shows by
default; set `PUBLIC_GOOGLE_AUTH=false` to hide it.

## Roadmap

- [x] Static site + brand design
- [x] Git auto-deploy (Cloudflare Pages)
- [x] Live schedule from Supabase + filters
- [x] Member login (Supabase Auth)
- [x] Class booking with live capacity
- [x] Google sign-in
- [ ] Stripe checkout for class packs & courses
- [ ] Gated course video (Bunny Stream)
- [ ] Custom domain

---

*Demo content: class times, teachers, and studios are sample data.*

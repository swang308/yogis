-- Yogis — close two gaps in the database rules
-- Run in the Supabase SQL editor AFTER booking-rules.sql. Safe to re-run.
--
-- 1. Members could write to `bookings` directly through the API (not only via
--    the Book / Cancel buttons). That skipped two rules that only live in the
--    book_session / cancel_booking functions: "no overlapping classes" and
--    "no cancelling in the last 2 hours". Now members can only READ their own
--    bookings; every booking change goes through those two functions, which
--    run with the owner's rights and check all the rules.
--    (Admins keep their own update policy from admin.sql.)
--
-- 2. Supabase's Security Advisor warns about functions that run with extra
--    rights but don't fix their search_path. handle_new_user() was one.

drop policy if exists "own bookings - insert" on bookings;
drop policy if exists "own bookings - update" on bookings;

create or replace function handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.members (id, full_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'))
  on conflict (id) do nothing;
  return new;
end;
$$;

-- Note: the `session_availability` view intentionally counts ALL bookings
-- (a member's own RLS view would only see their own). It returns numbers only,
-- never names, so the Security Advisor's "security definer view" notice for it
-- is expected.

-- Check (run separately) — should list only "own bookings - select" and the
-- admin policies:
--   select policyname, cmd from pg_policies where tablename = 'bookings';

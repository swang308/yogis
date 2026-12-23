-- Yogis — safety rules for the owner, enforced by the database
-- Run in the Supabase SQL editor AFTER admin-classes.sql. Safe to re-run.
--
-- The owner page already stops these mistakes, but a page is only a helper:
-- with the owner login, changes can also be sent straight to the API. These
-- rules make the database itself refuse them.
--
-- 1. A class's spots can't be set below the number of people already booked.
-- 2. A class that has bookings can't be deleted — deleting would silently
--    delete those bookings too. Cancel it on the owner page instead.
--    (An empty class added by mistake can still be deleted.)
-- 3. A class type (e.g. "Gentle Hatha") that is used on the timetable can't be
--    deleted — that would delete every one of its classes and their bookings.

-- 1. spots >= people booked
create or replace function guard_session_capacity()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_booked int;
begin
  if new.capacity is distinct from old.capacity then
    select count(*) into v_booked
      from bookings
     where session_id = new.id and status = 'booked';
    if new.capacity < v_booked then
      raise exception 'CAPACITY_BELOW_BOOKED' using errcode = 'P0001',
        detail = format('%s booked, capacity %s', v_booked, new.capacity);
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists sessions_capacity_guard on sessions;
create trigger sessions_capacity_guard
  before update of capacity on sessions
  for each row execute function guard_session_capacity();

-- 2. delete a class only if nobody has a booking row for it
drop policy if exists "admin delete sessions" on sessions;
drop policy if exists "admin delete empty sessions" on sessions;
create policy "admin delete empty sessions" on sessions for delete
  using (is_admin() and not exists (select 1 from bookings b where b.session_id = sessions.id));

-- 3. delete a class type only if no class on the timetable uses it
drop policy if exists "admin delete classes" on classes;
drop policy if exists "admin delete unused classes" on classes;
create policy "admin delete unused classes" on classes for delete
  using (is_admin() and not exists (select 1 from sessions s where s.class_id = classes.id));

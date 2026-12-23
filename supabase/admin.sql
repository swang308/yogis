-- Yogis — owner (admin) role
-- Run in the Supabase SQL editor AFTER schema.sql, booking.sql, booking-rules.sql.
-- Safe to re-run.
--
-- Why a separate `admins` table instead of an is_admin column on members:
-- members can already update their own members row (for name/avatar), so a
-- column there would let anyone make themselves admin. Nobody can write to
-- `admins` through the API — only you, here in the SQL editor.

create table if not exists admins (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table admins enable row level security;

-- You can see whether *you* are an admin; nobody can insert/update/delete via the API.
drop policy if exists "own admin row - select" on admins;
create policy "own admin row - select" on admins for select using (auth.uid() = user_id);

-- Helper used by all policies below. security definer so it can read admins
-- regardless of the caller's own RLS view.
create or replace function is_admin()
returns boolean
language sql stable
security definer
set search_path = public
as $$ select exists (select 1 from admins where user_id = auth.uid()) $$;

grant execute on function is_admin() to authenticated, anon;

-- ---------- admins can manage the timetable ----------
do $p$
declare t text;
begin
  foreach t in array array['studios','teachers','classes','sessions'] loop
    execute format('drop policy if exists "admin insert %1$s" on %1$I', t);
    execute format('drop policy if exists "admin update %1$s" on %1$I', t);
    execute format('drop policy if exists "admin delete %1$s" on %1$I', t);
    execute format('create policy "admin insert %1$s" on %1$I for insert with check (is_admin())', t);
    execute format('create policy "admin update %1$s" on %1$I for update using (is_admin()) with check (is_admin())', t);
    -- Deleting a class or class type would also delete people's bookings,
    -- so those two get stricter delete rules in owner-guards.sql.
    if t in ('studios', 'teachers') then
      execute format('create policy "admin delete %1$s" on %1$I for delete using (is_admin())', t);
    end if;
  end loop;
end
$p$;

-- ---------- admins can see all bookings and member names ----------
drop policy if exists "admin read bookings" on bookings;
create policy "admin read bookings" on bookings for select using (is_admin());

drop policy if exists "admin update bookings" on bookings;
create policy "admin update bookings" on bookings for update using (is_admin()) with check (is_admin());

drop policy if exists "admin read members" on members;
create policy "admin read members" on members for select using (is_admin());

-- ---------- class roster (names + emails) for one session ----------
-- Emails live in auth.users, which the API can't read, so this function
-- fetches them — but only for admins.
create or replace function admin_session_roster(p_session_id bigint)
returns table (member_id uuid, full_name text, email text, status text, booked_at timestamptz)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not is_admin() then
    raise exception 'NOT_ADMIN' using errcode = '42501';
  end if;
  return query
    select b.member_id, m.full_name, u.email::text, b.status, b.created_at
      from bookings b
      join members m on m.id = b.member_id
      join auth.users u on u.id = b.member_id
     where b.session_id = p_session_id
     order by b.status, b.created_at;
end;
$$;

revoke all on function admin_session_roster(bigint) from public;
grant execute on function admin_session_roster(bigint) to authenticated;

-- ============================================================
-- Make yourself the owner: put YOUR login email below, then run
-- just this statement (select it and press Run).
-- ============================================================
-- insert into admins (user_id)
-- select id from auth.users where email = 'you@example.com'
-- on conflict do nothing;
--
-- Check it worked (should list your email):
-- select u.email from admins a join auth.users u on u.id = a.user_id;

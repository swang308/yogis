-- Yogis — booking rules update
-- Run in the Supabase SQL editor AFTER booking.sql. Safe to re-run.
--
-- What changes:
--  1. "Has the class started?" now uses Toronto wall-clock time. Class times are
--     stored as UTC but mean studio-local time (see src/lib/time.js), so the old
--     check against real UTC now() let people book/cancel at the wrong hours.
--  2. A member cannot hold two bookings whose times overlap (CLASS_OVERLAP).
--  3. Cancelling is blocked in the last 2 hours before class (TOO_LATE_TO_CANCEL).

create or replace function studio_now()
returns timestamp
language sql stable
as $$ select now() at time zone 'America/Toronto' $$;

-- Class start as studio wall-clock time (stored value read as-is, no zone shift)
create or replace function studio_wall(ts timestamptz)
returns timestamp
language sql immutable
as $$ select ts at time zone 'UTC' $$;

-- ---------- capacity trigger: use studio time ----------
create or replace function enforce_session_capacity()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_capacity  int;
  v_starts_at timestamptz;
  v_booked    int;
begin
  if new.status is distinct from 'booked' then
    return new;
  end if;

  select capacity, starts_at into v_capacity, v_starts_at
    from sessions where id = new.session_id for update;

  if not found then
    raise exception 'NO_SUCH_SESSION' using errcode = 'P0002';
  end if;

  if studio_wall(v_starts_at) <= studio_now() then
    raise exception 'CLASS_STARTED' using errcode = 'P0001';
  end if;

  select count(*) into v_booked
    from bookings
   where session_id = new.session_id and status = 'booked'
     and id is distinct from new.id;

  if v_booked >= v_capacity then
    raise exception 'CLASS_FULL' using errcode = 'P0001';
  end if;

  return new;
end;
$$;

-- ---------- book_session: studio time + overlap check ----------
create or replace function book_session(p_session_id bigint)
returns table (spots_left int, result text)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid       uuid := auth.uid();
  v_capacity  int;
  v_starts_at timestamptz;
  v_duration  int;
  v_booked    int;
begin
  if v_uid is null then
    raise exception 'NOT_AUTHENTICATED' using errcode = '28000';
  end if;

  select capacity, starts_at, duration_min
    into v_capacity, v_starts_at, v_duration
    from sessions where id = p_session_id for update;

  if not found then
    raise exception 'NO_SUCH_SESSION' using errcode = 'P0002';
  end if;

  if studio_wall(v_starts_at) <= studio_now() then
    raise exception 'CLASS_STARTED' using errcode = 'P0001';
  end if;

  insert into members (id) values (v_uid) on conflict (id) do nothing;

  select count(*) into v_booked
    from bookings where session_id = p_session_id and status = 'booked';

  if exists (
    select 1 from bookings
     where session_id = p_session_id and member_id = v_uid and status = 'booked'
  ) then
    return query select (v_capacity - v_booked)::int, 'already_booked'::text;
    return;
  end if;

  -- Overlap: another booked class that starts before this one ends and ends after it starts
  if exists (
    select 1
      from bookings b
      join sessions s on s.id = b.session_id
     where b.member_id = v_uid
       and b.status = 'booked'
       and s.id <> p_session_id
       and s.starts_at < v_starts_at + make_interval(mins => v_duration)
       and s.starts_at + make_interval(mins => s.duration_min) > v_starts_at
  ) then
    raise exception 'CLASS_OVERLAP' using errcode = 'P0001';
  end if;

  if v_booked >= v_capacity then
    raise exception 'CLASS_FULL' using errcode = 'P0001';
  end if;

  insert into bookings (member_id, session_id, status)
  values (v_uid, p_session_id, 'booked')
      on conflict (member_id, session_id) do update set status = 'booked';

  return query select (v_capacity - v_booked - 1)::int, 'booked'::text;
end;
$$;

-- ---------- cancel_booking: 2-hour cutoff ----------
create or replace function cancel_booking(p_session_id bigint)
returns table (spots_left int, result text)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid       uuid := auth.uid();
  v_capacity  int;
  v_starts_at timestamptz;
  v_booked    int;
  v_rows      int;
begin
  if v_uid is null then
    raise exception 'NOT_AUTHENTICATED' using errcode = '28000';
  end if;

  select capacity, starts_at into v_capacity, v_starts_at
    from sessions where id = p_session_id for update;
  if not found then
    raise exception 'NO_SUCH_SESSION' using errcode = 'P0002';
  end if;

  if studio_wall(v_starts_at) - interval '2 hours' <= studio_now() then
    raise exception 'TOO_LATE_TO_CANCEL' using errcode = 'P0001';
  end if;

  update bookings set status = 'cancelled'
   where member_id = v_uid and session_id = p_session_id and status = 'booked';
  get diagnostics v_rows = row_count;

  select count(*) into v_booked
    from bookings where session_id = p_session_id and status = 'booked';

  return query select (v_capacity - v_booked)::int,
                      case when v_rows > 0 then 'cancelled' else 'not_booked' end;
end;
$$;

-- Re-assert grants (create or replace keeps them, but this is harmless)
do $grants$
begin
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    execute 'grant execute on function book_session(bigint)   to authenticated';
    execute 'grant execute on function cancel_booking(bigint) to authenticated';
  end if;
end
$grants$;

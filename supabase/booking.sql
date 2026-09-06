-- Yogis — class booking with live capacity
-- Run in the Supabase SQL editor AFTER schema.sql. Safe to re-run.
--
-- Why functions instead of plain inserts: capacity can't be expressed as a
-- column constraint, and two people clicking "Book" on the last spot at the
-- same moment would both pass a naive `spots_left > 0` check. Both paths below
-- take a row lock on the session first, so those two requests serialize and
-- the second one is rejected.

-- ============================================================
-- Backstop: enforce capacity on ANY write to bookings
-- ============================================================
-- RLS lets a member insert their own booking row directly through the REST
-- API, bypassing book_session(). This trigger makes that path safe too.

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
    return new;                         -- cancelling never needs a capacity check
  end if;

  -- Lock the session row: concurrent bookings for the same class queue here.
  select capacity, starts_at
    into v_capacity, v_starts_at
    from sessions
   where id = new.session_id
     for update;

  if not found then
    raise exception 'NO_SUCH_SESSION' using errcode = 'P0002';
  end if;

  if v_starts_at <= now() then
    raise exception 'CLASS_STARTED' using errcode = 'P0001';
  end if;

  select count(*)
    into v_booked
    from bookings
   where session_id = new.session_id
     and status = 'booked'
     and id is distinct from new.id;    -- don't count the row being written

  if v_booked >= v_capacity then
    raise exception 'CLASS_FULL' using errcode = 'P0001';
  end if;

  return new;
end;
$$;

drop trigger if exists bookings_capacity on bookings;
create trigger bookings_capacity
  before insert or update on bookings
  for each row execute function enforce_session_capacity();

-- ============================================================
-- book_session(session_id) -> (spots_left, status)
-- ============================================================
-- status is one of: 'booked' | 'already_booked'
-- Raises CLASS_FULL / CLASS_STARTED / NOT_AUTHENTICATED / NO_SUCH_SESSION.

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
  v_booked    int;
begin
  if v_uid is null then
    raise exception 'NOT_AUTHENTICATED' using errcode = '28000';
  end if;

  select capacity, starts_at
    into v_capacity, v_starts_at
    from sessions
   where id = p_session_id
     for update;

  if not found then
    raise exception 'NO_SUCH_SESSION' using errcode = 'P0002';
  end if;

  if v_starts_at <= now() then
    raise exception 'CLASS_STARTED' using errcode = 'P0001';
  end if;

  -- Profile row normally arrives via the on_auth_user_created trigger; this
  -- keeps bookings working for any account created before that existed.
  insert into members (id) values (v_uid) on conflict (id) do nothing;

  select count(*) into v_booked
    from bookings
   where session_id = p_session_id and status = 'booked';

  if exists (
    select 1 from bookings
     where session_id = p_session_id and member_id = v_uid and status = 'booked'
  ) then
    return query select (v_capacity - v_booked)::int, 'already_booked'::text;
    return;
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

-- ============================================================
-- cancel_booking(session_id) -> (spots_left, result)
-- ============================================================
-- status is one of: 'cancelled' | 'not_booked'

create or replace function cancel_booking(p_session_id bigint)
returns table (spots_left int, result text)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid      uuid := auth.uid();
  v_capacity int;
  v_booked   int;
  v_rows     int;
begin
  if v_uid is null then
    raise exception 'NOT_AUTHENTICATED' using errcode = '28000';
  end if;

  select capacity into v_capacity from sessions where id = p_session_id for update;
  if not found then
    raise exception 'NO_SUCH_SESSION' using errcode = 'P0002';
  end if;

  update bookings set status = 'cancelled'
   where member_id = v_uid and session_id = p_session_id and status = 'booked';
  get diagnostics v_rows = row_count;

  select count(*) into v_booked
    from bookings
   where session_id = p_session_id and status = 'booked';

  return query select (v_capacity - v_booked)::int,
                      case when v_rows > 0 then 'cancelled' else 'not_booked' end;
end;
$$;

-- Callable by signed-in members only; anon gets nothing.
-- Guarded so the script also runs on a plain Postgres, where Supabase's
-- `anon` / `authenticated` roles don't exist.
revoke all on function book_session(bigint)   from public;
revoke all on function cancel_booking(bigint) from public;

do $grants$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    execute 'revoke all on function book_session(bigint)   from anon';
    execute 'revoke all on function cancel_booking(bigint) from anon';
  end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    execute 'grant execute on function book_session(bigint)   to authenticated';
    execute 'grant execute on function cancel_booking(bigint) to authenticated';
  end if;
end
$grants$;

-- Yogis — owner dashboard support
-- Run in the Supabase SQL editor AFTER admin.sql. Safe to re-run.
-- Run this BEFORE deploying the /admin page (the site reads the new column).
--
-- Adds a "cancelled" flag to class times. The owner cancels a class instead of
-- deleting it, because deleting a session also deletes everyone's bookings
-- (on delete cascade) and members would never find out.

alter table sessions add column if not exists cancelled boolean not null default false;

-- Capacity trigger (from booking-rules.sql) + no booking into a cancelled class.
create or replace function enforce_session_capacity()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_capacity  int;
  v_starts_at timestamptz;
  v_cancelled boolean;
  v_booked    int;
begin
  if new.status is distinct from 'booked' then
    return new;
  end if;

  select capacity, starts_at, cancelled into v_capacity, v_starts_at, v_cancelled
    from sessions where id = new.session_id for update;

  if not found then
    raise exception 'NO_SUCH_SESSION' using errcode = 'P0002';
  end if;

  if v_cancelled then
    raise exception 'CLASS_CANCELLED' using errcode = 'P0001';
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

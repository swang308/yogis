-- Yogis — add a new term of weekly classes (ADDITIVE: never deletes anything)
--
-- Paste into: Supabase dashboard -> SQL Editor -> Run.
--
-- Unlike reschedule-oct-nov.sql, this does NOT delete from `sessions`, so
-- existing bookings are safe. It only inserts sessions that
--   * start in the future, and
--   * don't already exist (same class + teacher + studio + start time),
-- so it is safe to re-run.
--
-- To change the term: edit `term_start` (must be a MONDAY) and `weeks` below.
-- Currently: Mon Nov 30 2026 for 18 weeks -> ends Sun Apr 4 2027.
-- To change the weekly line-up, edit the pattern.
--
-- Times are stored as UTC and shown as-is on the site, so 07:00 displays as
-- 7:00 AM.

begin;

with term as (
  select date '2026-11-30' as term_start, 18 as weeks
),
pattern (class_name, teacher_name, studio_name, dow, at_time, duration_min, capacity) as (
  values
    -- Monday
    ('Sunrise Vinyasa',        'Marcus', 'Downtown',  0, '07:00', 60,  8),
    ('Lunch Flow Express',     'Jules',  'Downtown',  0, '12:15', 45,  5),
    ('Slow Flow & Breathwork', 'Ana',    'Riverside', 0, '18:00', 60, 10),
    -- Tuesday
    ('Gentle Hatha',           'Priya',  'Riverside', 1, '09:30', 60, 12),
    ('Strong Flow',            'Theo',   'Downtown',  1, '18:00', 60,  4),
    ('Candlelight Yin',        'Sofia',  'Riverside', 1, '19:30', 60,  7),
    -- Wednesday
    ('Sunrise Vinyasa',        'Marcus', 'Downtown',  2, '07:00', 60,  6),
    ('Lunch Flow Express',     'Jules',  'Downtown',  2, '12:15', 45,  9),
    ('Yin & Restore',          'Sofia',  'Riverside', 2, '18:00', 60, 11),
    -- Thursday
    ('Gentle Hatha',           'Priya',  'Riverside', 3, '09:30', 60, 12),
    ('Power Vinyasa',          'Theo',   'Downtown',  3, '18:00', 60,  3),
    -- Friday
    ('Sunrise Vinyasa',        'Marcus', 'Downtown',  4, '07:00', 60, 10),
    ('Unwind: Deep Stretch',   'Sofia',  'Riverside', 4, '17:30', 60,  8),
    -- Saturday
    ('Weekend Flow',           'Marcus', 'Downtown',  5, '09:00', 60, 14),
    ('Beginners'' Workshop',   'Priya',  'Riverside', 5, '11:00', 90,  6),
    -- Sunday
    ('Slow Sunday Flow',       'Ana',    'Riverside', 6, '10:00', 60,  9),
    ('Restorative Reset',      'Sofia',  'Downtown',  6, '17:00', 60, 12)
)

insert into sessions (class_id, teacher_id, studio_id, starts_at, duration_min, capacity)
select c.id, t.id, st.id, slot.starts_at, p.duration_min::int, p.capacity::int
from pattern p
cross join term
cross join generate_series(0, 1000) as w(n)
cross join lateral (
  select ((term.term_start + p.dow::int + w.n * 7) + p.at_time::time) at time zone 'UTC' as starts_at
) slot
join classes  c  on c.name  = p.class_name
join teachers t  on t.name  = p.teacher_name
join studios  st on st.name = p.studio_name
where w.n < term.weeks
  and slot.starts_at > now()
  and not exists (
    select 1 from sessions x
     where x.class_id = c.id and x.teacher_id = t.id and x.studio_id = st.id
       and x.starts_at = slot.starts_at
  );

commit;

-- Sanity check (run separately):
--   select min(starts_at), max(starts_at), count(*) from sessions where starts_at > now();

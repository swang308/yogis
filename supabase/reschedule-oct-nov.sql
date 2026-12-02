-- Yogis — reschedule: recurring weekly classes, Mon Oct 5 – Sun Nov 29 2026
--
-- Paste into: Supabase dashboard -> SQL Editor -> Run.
-- Replaces EVERY row in `sessions` with 8 weeks of the weekly pattern below
-- (17 classes/week = 136 sessions). Rows in `bookings` that point at the old
-- sessions cascade-delete. BOOKING IS NOW LIVE, so running this deletes real
-- members' bookings. To add classes safely, use add-term-dec-apr.sql instead.
--
-- Times are stored as UTC and shown as-is on the site, so 07:00 displays as
-- 7:00 AM. To change the weekly line-up later, edit the pattern and re-run.

begin;

delete from sessions;

with pattern (class_name, teacher_name, studio_name, dow, at_time, duration_min, capacity) as (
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
select
  c.id,
  t.id,
  st.id,
  ((date '2026-10-05' + p.dow::int + w.n * 7) + p.at_time::time) at time zone 'UTC',
  p.duration_min::int,
  p.capacity::int
from pattern p
cross join generate_series(0, 7) as w(n)
join classes  c  on c.name  = p.class_name
join teachers t  on t.name  = p.teacher_name
join studios  st on st.name = p.studio_name;

commit;

-- Sanity check (run separately):
--   select min(starts_at), max(starts_at), count(*) from sessions;
--   expected: 2026-10-05 07:00+00 | 2026-11-29 17:00+00 | 136

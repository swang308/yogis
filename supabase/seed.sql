-- Yogis — seed data (matches the schedule currently shown on the site)
-- Run in the Supabase SQL editor AFTER schema.sql. Safe to re-run only on an
-- empty database; running twice will create duplicate rows.

insert into studios (name, address, hours) values
  ('Downtown',  '128 Main Street', 'Mon–Fri 6:30a–9p · Sat–Sun 8a–6p'),
  ('Riverside', '4 River Walk',    'Mon–Fri 8a–8:30p · Sat–Sun 9a–5p');

insert into teachers (name) values
  ('Marcus'), ('Priya'), ('Jules'), ('Sofia'), ('Ana'), ('Theo');

insert into classes (name, level, duration_min) values
  ('Sunrise Vinyasa',        'All levels',   60),
  ('Lunch Flow Express',     'Intermediate', 45),
  ('Slow Flow & Breathwork', 'All levels',   60),
  ('Gentle Hatha',           'Beginner',     60),
  ('Strong Flow',            'Intermediate', 60),
  ('Candlelight Yin',        'All levels',   60),
  ('Yin & Restore',          'All levels',   60),
  ('Power Vinyasa',          'Advanced',     60),
  ('Unwind: Deep Stretch',   'All levels',   60),
  ('Weekend Flow',           'All levels',   60),
  ('Beginners'' Workshop',   'Beginner',     90),
  ('Slow Sunday Flow',       'All levels',   60),
  ('Restorative Reset',      'All levels',   60);

-- Sessions: a recurring weekly line-up repeated for 8 weeks,
-- Mon Oct 5 - Sun Nov 29 2026 (17 classes/week = 136 rows).
-- Times are stored as UTC and shown as-is on the site, so 07:00 displays as
-- 7:00 AM. capacity doubles as "spots left" until real bookings exist.
-- To reschedule later, see supabase/reschedule-oct-nov.sql.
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

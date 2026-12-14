// Yogis — studio content in ONE place.
//
// Every page reads prices, studios, courses, blog posts and contact details
// from this file. Change something here and it updates everywhere on the
// next build/deploy. The class timetable is different: it lives in the
// database (Supabase) and is managed on the owner page.

// Where members write to you. `.example` addresses cannot receive email —
// replace this with a real inbox before showing the site to anyone.
export const contactEmail = 'hello@yogis.example';

// Must match the cutoff in supabase/booking-rules.sql (interval '2 hours').
export const cancelCutoffHours = 2;

// Prices in whole dollars.
export const prices = {
  dropIn: 22,
  pack5: 95,
  pack10: 170,
  unlimitedMonth: 129,
  introWeek: 25,
  matRental: 2,
};

export const money = (n) => `$${n}`;

// `name` must match the studio name in the database `studios` table, because
// the schedule's location filter uses it.
export const studios = [
  {
    name: 'Downtown',
    title: 'Yogis Downtown',
    summary: 'Our flagship studio — two light-filled practice rooms, showers, and a tea bar in the heart of the city.',
    about: 'Our flagship studio — two light-filled practice rooms, showers, and a tea bar in the heart of the city. Arrive early, stay late.',
    address: '128 Main Street',
    hours: 'Mon–Fri 6:30a–9p · Sat–Sun 8a–6p',
    amenities: 'showers, lockers, mat & towel rental, tea bar',
    gettingHere: '2 min from Central Station · bike racks out front',
    accent: 'var(--blue)',
  },
  {
    name: 'Riverside',
    title: 'Yogis Riverside',
    summary: 'A calm space by the water. Smaller classes, warm wood floors, and sunset views from the mat.',
    about: 'A calm space by the water. Smaller classes, warm wood floors, and sunset views from the mat. Home of our yin, restorative, and beginner programs.',
    address: '4 River Walk',
    hours: 'Mon–Fri 8a–8:30p · Sat–Sun 9a–5p',
    amenities: 'lockers, mat & towel rental, changing rooms',
    gettingHere: 'riverside path · free 2-hr parking on River Rd',
    accent: 'var(--lavender)',
  },
];

export const courses = [
  {
    name: 'Foundations of Yoga',
    summary: "21 days to a confident practice. Learn breath, alignment, and the poses you'll meet in every class.",
    points: ['Daily 15–25 minute classes', 'Pose library with alignment cues', 'No equipment beyond a mat'],
    lessons: 21,
    price: 49,
    accent: 'var(--blue)',
  },
  {
    name: 'Flexibility Reset',
    summary: 'A 4-week deep-stretch series for tight hips, hamstrings, and shoulders. 20 minutes a day.',
    points: ['Progressive week-by-week plan', 'Morning and evening variants', 'Desk-worker friendly'],
    lessons: 28,
    price: 59,
    accent: 'var(--lavender)',
  },
  {
    name: 'Strong Flow',
    summary: 'Build strength and balance with progressive vinyasa. Arm balances and inversions, step by step.',
    points: ['4 phases, 4 lessons each', 'Drills for crow, headstand, handstand', 'Modifications for every level'],
    lessons: 16,
    price: 69,
    accent: 'var(--purple)',
  },
];

// Newest first. The homepage shows the first three.
export const posts = [
  { title: 'What to expect in your first yoga class', date: 'Jul 2, 2026', teaser: 'Where to stand, what to bring, and why nobody is looking at you. A friendly walkthrough of your first 60 minutes.' },
  { title: '5 morning stretches that take 5 minutes', date: 'Jun 24, 2026', teaser: 'A tiny routine you can do before coffee. No mat required, pajamas acceptable.' },
  { title: 'Yin vs. restorative: which one do you need?', date: 'Jun 15, 2026', teaser: 'They look similar from the door, but they work very differently. How to pick the right slow class for today.' },
  { title: 'Breathing for deadlines: box breath at your desk', date: 'Jun 5, 2026', teaser: 'The two-minute breath pattern our teachers use before teaching — and why it works under pressure.' },
  { title: 'How often should you actually practice?', date: 'May 27, 2026', teaser: 'The honest answer is less than Instagram says and more than never. Finding a rhythm that survives real life.' },
  { title: 'Meet the teachers: Ana on slow flow', date: 'May 18, 2026', teaser: 'Why our slowest class is the hardest one she teaches, and what she wishes every student knew.' },
];

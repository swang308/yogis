// Class times are stored as UTC but mean "wall-clock at the studio" (07:00
// shows as 7:00 AM). To ask "has it started?" we therefore compare against the
// current wall-clock time at the studio, not real UTC.
export const STUDIO_TZ = 'America/Toronto';

// Current studio wall-clock time, written the same way the data is stored,
// e.g. "2026-12-02T16:26:00Z".
export function studioNowIso() {
  const s = new Date().toLocaleString('sv-SE', { timeZone: STUDIO_TZ }); // "2026-12-02 16:26:00"
  return s.replace(' ', 'T') + 'Z';
}

// Today's date at the studio, "YYYY-MM-DD".
export const studioToday = () => studioNowIso().slice(0, 10);

// Add whole days to a "YYYY-MM-DD" string.
export function addDays(isoDate, n) {
  const d = new Date(`${isoDate}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + n);
  return d.toISOString().slice(0, 10);
}

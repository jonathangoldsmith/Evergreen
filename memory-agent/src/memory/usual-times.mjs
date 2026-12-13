// What the person said they usually want. A "Usually" answer carries what they picked, and one answer is enough:
//   - a time ("too early" or "too late", moved to 08:30): for each weekday and hour, the latest such answer is in effect,
//     and a planned workout that starts in that hour moves to the picked time on the same day (learning loop Part 1);
//   - a length ("too long", cut to 25 min), kept easy ("too hard") or left off ("not today"): for each weekday and
//     activity, the latest answer of each kind is in effect, and that weekday's workout of that activity is at most that
//     long, counts as eased, or is left off (Part 3, D42 to D44, D54).
// A plain "not today" (a skip, D46) changes no plan; recentSkips lists the ones that stood, for the two-skip question.
import { recover, forgetRecommendation, REASONS, parseTap } from '../store/index.mjs';
import { tapsOf } from '../store/derive.mjs';
import { readTime, bounds, clock, overlaps, toLocal } from './calendar-agent.mjs';

// The memory's activity words and the HealthKit names the phone and the harness plan with. One list: the reverse is derived.
export const ACTIVITY_TYPE = Object.freeze({
  run: 'Running', walk: 'Walking', cycle: 'Cycling', swim: 'Swimming', strength: 'TraditionalStrengthTraining', yoga: 'Yoga',
  hike: 'Hiking', row: 'Rowing', elliptical: 'Elliptical', hiit: 'HighIntensityIntervalTraining', pilates: 'Pilates', dance: 'Dance',
});
export const ACTIVITY_WORD = Object.freeze({
  ...Object.fromEntries(Object.entries(ACTIVITY_TYPE).map(([word, type]) => [type, word])), FunctionalStrengthTraining: 'strength',
});

const MINUTE = 60_000;
const DAY_MS = 24 * 60 * MINUTE;
const MAX_HOPS = 4;
const slotKey = (weekday, hour) => `${weekday}:${hour}`;
const dayKey = (weekday, activity) => `${weekday}:${activity}`;
const KINDS = { length: 'cut', easy: 'easy', off: 'off' };

const allTaps = (store) => {
  const feedback = store.read('feedback');
  return Object.keys(REASONS).flatMap((reason) => tapsOf(feedback, reason))
    .sort((a, b) => a.at - b.at || (a.recId < b.recId ? -1 : a.recId > b.recId ? 1 : 0));
};
const linesById = (store) => new Map((store.read('feedback')?.facts ?? []).map((f) => [parseTap(f.text)?.recId, f.text]));

/** { ok: true, usual: [{ weekday, hour, picked, reason, line }] } with one entry per weekday and hour, or { ok: false, error }. */
export function usualTimes(store) {
  if (!recover(store).ok) return { ok: false, error: 'memory unavailable' };
  const lines = linesById(store);
  const latest = new Map();
  for (const t of allTaps(store).filter((x) => x.picked)) latest.set(slotKey(t.weekday, t.hour), t);
  return { ok: true, usual: [...latest.values()].map(({ weekday, hour, picked, reason, recId }) => ({ weekday, hour, picked, reason, line: lines.get(recId) })) };
}

/**
 * The length, easy and left-off answers in effect: { ok, lengths, easy, off }, each a list with one entry per weekday and
 * activity: { weekday, activity, hour, reason, line, recId } plus `minutes` for a length. Or { ok: false, error }.
 */
export function answersInEffect(store) {
  if (!recover(store).ok) return { ok: false, error: 'memory unavailable' };
  const lines = linesById(store);
  const out = { length: new Map(), easy: new Map(), off: new Map() };
  for (const t of allTaps(store)) {
    for (const [kind, field] of Object.entries(KINDS)) {
      if (t[field]) out[kind].set(dayKey(t.weekday, t.activity), t);
    }
  }
  const entry = ({ weekday, activity, hour, reason, recId, cut }) => ({
    weekday, activity, hour, reason, line: lines.get(recId), recId, ...(cut ? { minutes: cut } : {}),
  });
  return { ok: true, lengths: [...out.length.values()].map(entry), easy: [...out.easy.values()].map(entry), off: [...out.off.values()].map(entry) };
}

/**
 * The skips that stood (plain "not today" taps still stored; an undone one is forgotten, D47) in the `days` before `now`,
 * per weekday and activity: [{ weekday, activity, hour, at: [ms, ...], ids: [recId, ...] }], `hour` being the latest skip's.
 */
export function recentSkips(store, now, days = 28) {
  if (!recover(store).ok) return [];
  const nowMs = readTime(now);
  const groups = new Map();
  for (const t of allTaps(store)) {
    // No upper bound: a tap carries the real time, and a demo's `now` is the story clock, which may be earlier.
    if (t.reason !== 'not_today' || t.off || t.at < nowMs - days * DAY_MS) continue;
    const g = groups.get(dayKey(t.weekday, t.activity)) ?? { weekday: t.weekday, activity: t.activity, hour: t.hour, at: [], ids: [] };
    g.hour = t.hour;
    g.at.push(t.at);
    g.ids.push(t.recId);
    groups.set(dayKey(t.weekday, t.activity), g);
  }
  return [...groups.values()];
}

/** Forget every answer with a picked time for one weekday and hour. True when there was one and all are gone. */
export function forgetUsual(store, weekday, hour) {
  if (!recover(store).ok) return false;
  const hits = allTaps(store).filter((t) => t.picked && t.weekday === weekday && t.hour === hour);
  return hits.length > 0 && hits.every((t) => forgetRecommendation(store, t.recId));
}

/** Forget every answer of one kind (length, easy or off) for one weekday and activity word. True when there was one and all are gone. */
export function forgetAnswer(store, kind, weekday, activity) {
  if (!recover(store).ok || !Object.hasOwn(KINDS, kind)) return false;
  const hits = allTaps(store).filter((t) => t[KINDS[kind]] && t.weekday === weekday && t.activity === activity);
  return hits.length > 0 && hits.every((t) => forgetRecommendation(store, t.recId));
}

/**
 * The plan rows the answers change: [{ id, activity, beforeStart, start, end, easy?, skip? }].
 * A usual time moves a row on its day, between 06:00 and 22:00, clear of busy times and other rows; a row under a busy
 * time keeps its time for the host's own calendar rule. When the new hour has its own usual time, that one applies next
 * (the person moved it again), a few hops at most. Then, for the row's weekday and activity: a length answer cuts it to
 * at most that many minutes (never longer than planned), a kept-easy answer marks it easy, and a left-off answer marks it
 * skipped instead of anything else. Rows that already started are left alone.
 */
export function buildUsualDraft({ plan, busy = [], usual = [], answers = {}, now, timeZone }) {
  const nowMs = readTime(now);
  const local = clock(timeZone);
  const busyBounds = busy.map(bounds);
  const rows = plan.map((item) => ({ item, ...bounds(item) }));
  const picked = new Map(usual.map((u) => [slotKey(u.weekday, u.hour), Number(u.picked.slice(0, 2)) * 60 + Number(u.picked.slice(3))]));
  const byDay = (list) => new Map((list ?? []).map((a) => [dayKey(a.weekday, a.activity), a]));
  const lengths = byDay(answers.lengths);
  const easy = byDay(answers.easy);
  const off = byDay(answers.off);
  const changes = [];
  for (const row of rows) {
    if (row.start <= nowMs) continue;
    const day = local(row.start);
    const key = dayKey(day.weekday, ACTIVITY_WORD[row.item.activity] ?? row.item.activity);
    const base = { id: row.item.id, activity: row.item.activity, beforeStart: row.item.start };
    if (off.has(key)) {
      changes.push({ ...base, start: row.item.start, end: row.item.end, skip: true });
      continue;
    }
    const moved = busyBounds.some((block) => overlaps(row, block)) ? null : movedStart(row, rows, busyBounds, picked, local, day, nowMs);
    const start = moved ?? row.start;
    const length = lengths.get(key)?.minutes;
    const end = start + Math.min(row.end - row.start, length ? length * MINUTE : Infinity);
    const isEasy = easy.has(key);
    if (moved === null && end === row.end && !isEasy) continue;
    changes.push({
      ...base,
      start: moved === null ? row.item.start : toLocal(local(start), start),
      end: moved === null && end === row.end ? row.item.end : toLocal(local(end), end),
      ...(isEasy ? { easy: true } : {}),
    });
  }
  return changes;
}

// Where a usual time moves a row, or null when it stays: the hops, then the day, hours, busy and other-row checks.
function movedStart(row, rows, busyBounds, picked, local, day, nowMs) {
  let start = row.start;
  const seen = new Set();
  for (let hop = 0; hop < MAX_HOPS; hop++) {
    const at = local(start);
    const key = slotKey(at.weekday, at.hour);
    if (!picked.has(key) || seen.has(key)) break;
    seen.add(key);
    start += (picked.get(key) - (at.hour * 60 + at.minute)) * MINUTE;
  }
  const end = start + (row.end - row.start);
  const from = local(start);
  const to = local(end);
  const reserved = [...busyBounds, ...rows.filter((other) => other !== row)];
  if (start === row.start || start <= nowMs || from.date !== day.date || to.date !== day.date || from.hour < 6
    || to.hour > 22 || (to.hour === 22 && to.minute > 0) || reserved.some((block) => overlaps({ start, end }, block))) return null;
  return start;
}

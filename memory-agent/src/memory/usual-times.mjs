// The times the person said they usually want. A "Usually" answer can carry the time the person moved the workout to.
// For each weekday and hour, the latest such answer is in effect: a planned workout that starts in that hour moves to
// the picked time on the same day. One answer is enough.
import { recover, forgetRecommendation, REASONS, parseTap } from '../store/index.mjs';
import { tapsOf } from '../store/derive.mjs';
import { readTime, bounds, clock, overlaps, toLocal } from './calendar-agent.mjs';

const MINUTE = 60_000;
const MAX_HOPS = 4;
const slotKey = (weekday, hour) => `${weekday}:${hour}`;
const pickedTaps = (store) => {
  const feedback = store.read('feedback');
  return Object.keys(REASONS).flatMap((reason) => tapsOf(feedback, reason)).filter((t) => t.picked)
    .sort((a, b) => a.at - b.at || (a.recId < b.recId ? -1 : a.recId > b.recId ? 1 : 0));
};

/** { ok: true, usual: [{ weekday, hour, picked, reason, line }] } with one entry per weekday and hour, or { ok: false, error }. */
export function usualTimes(store) {
  if (!recover(store).ok) return { ok: false, error: 'memory unavailable' };
  const lines = new Map((store.read('feedback')?.facts ?? []).map((f) => [parseTap(f.text)?.recId, f.text]));
  const latest = new Map();
  for (const t of pickedTaps(store)) latest.set(slotKey(t.weekday, t.hour), t);
  return { ok: true, usual: [...latest.values()].map(({ weekday, hour, picked, reason, recId }) => ({ weekday, hour, picked, reason, line: lines.get(recId) })) };
}

/** Forget every answer with a picked time for one weekday and hour. True when there was one and all are gone. */
export function forgetUsual(store, weekday, hour) {
  if (!recover(store).ok) return false;
  const hits = pickedTaps(store).filter((t) => t.weekday === weekday && t.hour === hour);
  return hits.length > 0 && hits.every((t) => forgetRecommendation(store, t.recId));
}

/**
 * The plan rows a usual time moves: [{ id, activity, beforeStart, start, end }]. A row under a busy time stays for the
 * host's own calendar rule. A move must stay on its day, between 06:00 and 22:00, clear of busy times and other rows.
 * When the new hour has its own usual time, that one applies next (the person moved it again), a few hops at most.
 */
export function buildUsualDraft({ plan, busy = [], usual = [], now, timeZone }) {
  const nowMs = readTime(now);
  const local = clock(timeZone);
  const busyBounds = busy.map(bounds);
  const rows = plan.map((item) => ({ item, ...bounds(item) }));
  const picked = new Map(usual.map((u) => [slotKey(u.weekday, u.hour), Number(u.picked.slice(0, 2)) * 60 + Number(u.picked.slice(3))]));
  const changes = [];
  for (const row of rows) {
    if (row.start <= nowMs || busyBounds.some((block) => overlaps(row, block))) continue;
    const day = local(row.start);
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
      || to.hour > 22 || (to.hour === 22 && to.minute > 0) || reserved.some((block) => overlaps({ start, end }, block))) continue;
    changes.push({ id: row.item.id, activity: row.item.activity, beforeStart: row.item.start, start: toLocal(from, start), end: toLocal(to, end) });
  }
  return changes;
}

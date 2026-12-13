// The phone bundle runs in a bare JavaScript context (Node's vm: no require, no process, no timers), the way JavaScriptCore runs it,
// and gives exactly what the modules give when called directly.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';
import { MemoryStore, recordFeedback, forgetRecommendation, forgetFactKey } from '../src/store/index.mjs';
import { rollDay } from '../src/memory/roll.mjs';
import { plannerText } from '../src/memory/planner-text.mjs';
import { usualTimes, buildUsualDraft } from '../src/memory/usual-times.mjs';
import { makeMemoryIO } from './memory-io.mjs';

const USER = `usr_${'d4'.repeat(8)}`;
const snapshot = JSON.parse(fs.readFileSync(new URL('../fixtures/personas/half_marathon.json', import.meta.url), 'utf8'));
const MIDNIGHT = '2026-11-18T00:00:00-08:00';
const base = { root: '/mem', user: USER };

let bundle = null;
try { bundle = await (await import('../scripts/build-phone.mjs')).buildPhone(); } catch { /* esbuild is a devDependency; without it these tests are skipped */ }
const skip = bundle === null ? 'esbuild is not installed' : false;

function phone() {
  const mem = makeMemoryIO();
  const context = vm.createContext({});
  context.memoryIO = mem.io;
  vm.runInContext(bundle, context);
  const call = (name, args) => JSON.parse(context[name](JSON.stringify({ ...base, ...args })));
  return { mem, call, context };
}
const direct = () => {
  const mem = makeMemoryIO();
  return { mem, store: new MemoryStore('/mem', USER, { io: mem.io }) };
};

test('the bundle is one script with no imports, and sets the seven global functions', { skip }, () => {
  assert.ok(!/^\s*(import|export)\s/m.test(bundle));
  const { context } = phone();
  for (const name of ['memoryRoll', 'memoryTap', 'memoryForget', 'memoryPlannerText', 'memoryDraft', 'memoryFlush', 'memoryAck']) assert.equal(typeof context[name], 'function', name);
});

test('roll, tap, forget and planner text through the bundle equal the modules called directly', { skip }, () => {
  const p = phone();
  const d = direct();
  const tap = { recId: 'rec_00000001', activity: 'run', weekday: 3, hour: 7, action: 'declined', reason: 'too_early', now: '2026-11-17T12:00:00.000Z' };

  assert.deepEqual(p.call('memoryRoll', { snapshot, now: MIDNIGHT }), rollDay({ store: d.store, snapshot, now: MIDNIGHT }));
  assert.deepEqual(p.call('memoryTap', tap), recordFeedback(d.store, tap));
  assert.deepEqual(p.call('memoryPlannerText', {}), plannerText(d.store));
  assert.deepEqual(p.call('memoryForget', { what: 'recommendation', recId: 'rec_00000001' }), { ok: forgetRecommendation(d.store, 'rec_00000001') });
  assert.deepEqual(p.call('memoryForget', { what: 'day', date: '2026-11-10' }), { ok: forgetFactKey(d.store, 'daily', '2026-11-10') });
  assert.deepEqual(p.call('memoryPlannerText', {}), plannerText(d.store));
  assert.deepEqual(p.mem.dump('/mem'), d.mem.dump('/mem'));
  assert.ok(Object.keys(p.mem.dump('/mem')).length >= 2);
});

test('failures come back as { ok: false, error } and never throw', { skip }, () => {
  const { call, context } = phone();
  assert.deepEqual(call('memoryRoll', { snapshot: {}, now: MIDNIGHT }).ok, false);
  assert.deepEqual(call('memoryForget', { what: 'everything' }), { ok: false, error: 'unknown what' });
  assert.equal(JSON.parse(context.memoryTap('not json')).ok, false);
  context.memoryIO = undefined;
  assert.equal(JSON.parse(context.memoryPlannerText(JSON.stringify(base))).ok, false);
});

const WED_RUN = { id: 'plan-me-2026-11-25-running', activity: 'Running', start: '2026-11-25T07:00:00-08:00', end: '2026-11-25T07:45:00-08:00' };
const DRAFT = { plan: [WED_RUN], busy: [], now: '2026-11-23T09:00:00-08:00', timeZone: 'America/Los_Angeles' };
const NONE = { lengths: [], easy: [], off: [] };
const early = (n) => ({ recId: `rec_0000000${n}`, weekday: 3, hour: 7, action: 'declined', reason: 'too_early', now: `2026-11-1${n}T12:00:00.000Z` });

test('one "Usually" answer with a picked time moves the matching workout, the same as the modules called directly', { skip }, () => {
  const p = phone();
  const d = direct();
  assert.deepEqual(p.call('memoryDraft', DRAFT), { ok: true, changes: [], learned: [], answers: NONE, skips: [] });
  assert.equal(p.call('memoryTap', { ...early(7), activityType: 'Running', picked: '08:30' }).written, true);
  recordFeedback(d.store, { ...early(7), activity: 'run', picked: '08:30' });
  assert.deepEqual(p.mem.dump('/mem'), d.mem.dump('/mem'));

  const draft = p.call('memoryDraft', DRAFT);
  const { usual } = usualTimes(d.store);
  assert.deepEqual(draft.changes, buildUsualDraft({ ...DRAFT, usual }));
  assert.deepEqual(draft.changes.map(({ id, start, end }) => ({ id, start, end })),
    [{ id: WED_RUN.id, start: '2026-11-25T08:30:00-08:00', end: '2026-11-25T09:15:00-08:00' }]);
  assert.deepEqual(draft.learned, [{ weekday: 3, hour: 7, picked: '08:30', reason: 'too_early',
    line: 'Declined 1 run suggested for Wed 07:00 as too early, moved to 08:30 (recommendation rec_00000007)' }]);

  assert.deepEqual(p.call('memoryForget', { what: 'usual', weekday: 3, hour: 7 }), { ok: true });
  assert.deepEqual(p.call('memoryDraft', DRAFT), { ok: true, changes: [], learned: [], answers: NONE, skips: [] });
  assert.equal(p.call('memoryTap', { ...early(8), activityType: 'Running', picked: '8:30' }).written, false);
});

test('a tap maps both HealthKit strength types and refuses an activity the memory has no word for', { skip }, () => {
  const { call, mem } = phone();
  assert.equal(call('memoryTap', { ...early(7), activityType: 'FunctionalStrengthTraining' }).written, true);
  assert.match(JSON.stringify(mem.dump('/mem')), /Declined 1 strength suggested for Wed 07:00 as too early/);
  assert.equal(call('memoryTap', { ...early(8), activityType: 'Curling' }).written, false);
});

test('a draft that cannot run comes back as { ok: false } and never throws', { skip }, () => {
  const { call, context } = phone();
  assert.equal(call('memoryDraft', { ...DRAFT, plan: [{ ...WED_RUN, end: WED_RUN.start }] }).ok, false);
  context.memoryIO = undefined;
  assert.equal(JSON.parse(context.memoryDraft(JSON.stringify({ ...base, ...DRAFT }))).ok, false);
});

const ans = (n, reason, extra, weekday = 3, hour = 7) => ({ recId: `rec_0000001${n}`, weekday, hour, action: 'declined', reason, now: `2026-11-1${n}T12:00:00.000Z`, activityType: 'Running', ...extra });

test('length, kept-easy and left-off answers change the matching workout by weekday and activity, and can be forgotten (D42 to D44, D54)', { skip }, () => {
  const p = phone();
  assert.equal(p.call('memoryTap', ans(1, 'too_long', { cut: 25 })).written, true);
  assert.equal(p.call('memoryTap', ans(2, 'too_hard', { easy: true })).written, true);
  const later = { ...WED_RUN, start: '2026-11-25T18:00:00-08:00', end: '2026-11-25T18:45:00-08:00' };   // any hour that weekday (D43)
  let draft = p.call('memoryDraft', { ...DRAFT, plan: [later] });
  assert.deepEqual(draft.changes, [{ id: WED_RUN.id, activity: 'Running', beforeStart: later.start, start: later.start, end: '2026-11-25T18:25:00-08:00', easy: true }]);
  assert.deepEqual(draft.answers.lengths.map(({ weekday, activity, activityType, minutes }) => ({ weekday, activity, activityType, minutes })),
    [{ weekday: 3, activity: 'run', activityType: 'Running', minutes: 25 }]);
  assert.equal(draft.answers.easy.length, 1);
  // A workout already at or under the length is left alone; another activity that day is untouched.
  const short = { ...WED_RUN, end: '2026-11-25T07:20:00-08:00' };
  const walk = { id: 'walk', activity: 'Walking', start: '2026-11-25T12:00:00-08:00', end: '2026-11-25T12:45:00-08:00' };
  assert.deepEqual(p.call('memoryDraft', { ...DRAFT, plan: [walk] }).changes, []);
  assert.deepEqual(p.call('memoryDraft', { ...DRAFT, plan: [short] }).changes.map((c) => c.end), [short.end]);   // only easy
  assert.equal(p.call('memoryTap', ans(3, 'not_today', { off: true })).written, true);
  draft = p.call('memoryDraft', DRAFT);
  assert.deepEqual(draft.changes, [{ id: WED_RUN.id, activity: 'Running', beforeStart: WED_RUN.start, start: WED_RUN.start, end: WED_RUN.end, skip: true }]);
  for (const kind of ['off', 'easy', 'length']) assert.deepEqual(p.call('memoryForget', { what: 'answer', kind, weekday: 3, activityType: 'Running' }), { ok: true });
  assert.deepEqual(p.call('memoryDraft', DRAFT), { ok: true, changes: [], learned: [], answers: NONE, skips: [] });
  assert.deepEqual(p.call('memoryForget', { what: 'answer', kind: 'off', weekday: 3, activityType: 'Running' }), { ok: false });
});

test('the skips that stood in the last 4 weeks come back per weekday and activity; a forgotten one does not (D47, D54)', { skip }, () => {
  const p = phone();
  const skipAt = (n, date) => ({ recId: `rec_0000002${n}`, weekday: 4, hour: 18, action: 'declined', reason: 'not_today', now: `${date}T12:00:00.000Z`, activityType: 'Running' });
  assert.equal(p.call('memoryTap', skipAt(1, '2026-10-20')).written, true);   // more than 4 weeks before DRAFT.now
  assert.equal(p.call('memoryTap', skipAt(2, '2026-11-13')).written, true);
  assert.equal(p.call('memoryTap', skipAt(3, '2026-11-20')).written, true);
  let { skips } = p.call('memoryDraft', DRAFT);
  assert.deepEqual(skips.map(({ weekday, activity, activityType, hour, at }) => ({ weekday, activity, activityType, hour, n: at.length })),
    [{ weekday: 4, activity: 'run', activityType: 'Running', hour: 18, n: 2 }]);
  assert.deepEqual(p.call('memoryForget', { what: 'recommendation', recId: 'rec_00000023' }), { ok: true });   // Undo of that skip
  ({ skips } = p.call('memoryDraft', DRAFT));
  assert.equal(skips[0].at.length, 1);
  assert.equal(p.call('memoryDraft', { ...DRAFT, now: '2026-11-13T01:00:00-08:00' }).skips[0].at.length, 2);   // an earlier demo clock still counts it
  assert.deepEqual(p.call('memoryDraft', DRAFT).changes, []);                 // a skip changes no plan
});

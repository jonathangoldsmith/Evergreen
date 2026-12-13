// The shared cases in contract/fixtures/preferences.json: the answers give the lines the harness reads, and the draft
// changes the rows the harness's copy of the rule must change too (harness/tests/test_workouts.py runs the same file).
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { MemoryStore, recordFeedback } from '../src/store/index.mjs';
import { usualTimes, answersInEffect, buildUsualDraft } from '../src/memory/usual-times.mjs';
import { makeMemoryIO } from './memory-io.mjs';

const fixture = JSON.parse(readFileSync(new URL('../../contract/fixtures/preferences.json', import.meta.url), 'utf8'));

for (const c of fixture.cases) {
  test(`preferences fixture: ${c.name}`, () => {
    const store = new MemoryStore('/mem', `usr_${'a7'.repeat(8)}`, { io: makeMemoryIO().io });
    for (const tap of c.taps) assert.equal(recordFeedback(store, tap).written, true);
    const { usual } = usualTimes(store);
    const { lengths, easy, off } = answersInEffect(store);
    assert.deepEqual([...usual, ...lengths, ...easy, ...off].map((u) => u.line).sort(), [...c.lines].sort());
    const changes = buildUsualDraft({ plan: c.plan, busy: c.busy, usual, answers: { lengths, easy, off }, now: fixture.now, timeZone: fixture.timeZone })
      .map(({ id, start, end, easy: e, skip }) => ({ id, start, end, ...(e ? { easy: true } : {}), ...(skip ? { skip: true } : {}) }));
    assert.deepEqual(changes, c.changes);
  });
}

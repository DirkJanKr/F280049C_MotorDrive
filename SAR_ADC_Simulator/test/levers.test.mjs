// Levers (2 Dec review): every lever moves what it should, against the design as it is now.
import test from 'node:test';
import assert from 'node:assert/strict';
import { createValues } from '../src/workbench/values.js';
import { W_DESIGN } from '../src/workbench/weights.js';
import { runLevers, LEVERS } from '../src/workbench/levers.js';

const r = runLevers(createValues(), { weightMode: 'custom', customWeights: W_DESIGN });
const row = (id) => r.rows.find((x) => x.id === id);

test('read-slot calibration and lower comparator noise raise the ENOB; a 10-bit word lowers it; no target is set', () => {
  assert.ok(row('out10').d.enob < -0.05);
  assert.ok(row('slot').d.enob > 0.05);
  assert.deepEqual(r.forEnob.map((x) => x.id).sort(), ['noise', 'slot']);
  assert.ok(r.withEnob.enob > r.base.enob);
  assert.equal(r.base.aim, null);
});

test('comparator noise 100 to 50 µV gains ENOB for four times the comparator energy', () => {
  assert.ok(row('noise').d.enob > 0);
  assert.ok(Math.abs(row('noise').d.energy - 4) < 1e-9);
});

test('time: the offset comparison out saves one bit cycle; the extra halving step adds one', () => {
  assert.ok(Math.abs(row('offTx').d.convTyp + r.base.cycle) < 1e-15);
  assert.ok(Math.abs(row('halfStep').d.convTyp - r.base.cycle) < 1e-15);
  assert.equal(row('halfStep').m.decisions, 13);
  assert.ok(row('gates').d.convTyp < 0);
  assert.ok(r.withTime.convTyp < r.base.convTyp);
});

test('every lever names its cost, who decides and why', () => {
  for (const L of LEVERS) assert.ok(L.cost && L.who && L.why, L.id);
});

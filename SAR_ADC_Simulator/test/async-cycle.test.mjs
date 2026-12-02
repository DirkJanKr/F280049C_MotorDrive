// Asynchronous bit cycle (numbers 1 to 5) and the MOM matching cases of 2 Dec.
import test from 'node:test';
import assert from 'node:assert/strict';
import { asyncCycle } from '../src/zaan/model/timingBudget.js';
import { mismatchCoefficient, momCoefficient } from '../src/workbench/design.js';

const WANG = { t1: 366e-12, t2: 736e-12, t3: 263e-12, t4: 783e-12, t5: 511e-12, over: 0.57e-9, period: 25e-9 };
const near = (a, b) => Math.abs(a - b) < 1e-15;

test('Wang post-layout numbers: cycle 2148 ps, window 1271 ps, 11 cycles fit, so 10 decisions + offset', () => {
  const c = asyncCycle(WANG);
  assert.ok(near(c.cycle, 2148e-12));
  assert.ok(near(c.window, 1271e-12));
  assert.equal(c.fit, 11);
  assert.equal(c.decisions, 10);
  assert.ok(near(c.conversion(10), 0.57e-9 + 11 * 2148e-12));
});

test('the slow factor scales cycle, window and the read, short and reset time', () => {
  const c = asyncCycle({ ...WANG, k: 1.4 });
  assert.ok(near(c.cycle, 1.4 * 2148e-12));
  assert.ok(near(c.window, 1.4 * 1271e-12));
  assert.equal(c.fit, 8); // (25 - 0.798) / 3.0072 = 8.05
});

test('MOM cases: baseline = MIM pair coefficient at the MOM density, worst case three times that, stand-in unchanged', () => {
  const mim = mismatchCoefficient(0.01, 2e-3);
  assert.ok(Math.abs(momCoefficient('foundry baseline', 0.0103, 0.01, 0.5e-3) - 0.5 * mim) < 1e-12);
  assert.ok(Math.abs(momCoefficient('foundry worst case', 0.0103, 0.01, 0.5e-3) - 1.5 * mim) < 1e-12);
  assert.ok(Math.abs(momCoefficient('stand-in (27 Nov, outdated)', 0.0103, 0.01, 0.5e-3) - 1.03) < 1e-12);
});

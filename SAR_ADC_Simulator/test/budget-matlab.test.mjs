// Noise budget against the MATLAB steps, at the workbench defaults.
// The MATLAB numbers come from Zaan_MATLAB/steps/local_run.txt (run of 9 Dec; that file is git ignored,
// so the numbers are copied here): step 03 (memory cell kT/C) and step 20 (CDAC kT/C, comparator).
// Step 20 simulates the comparator at 45 uV rms; the workbench default is 100 uV, so the line is
// compared as charge per volt of comparator noise (C node at the last decision).
import test from 'node:test';
import assert from 'node:assert/strict';
import { createValues } from '../src/workbench/values.js';
import { design } from '../src/workbench/design.js';
import { W_DESIGN } from '../src/workbench/weights.js';

const MATLAB = {
  samp: { simulated: 0.189e-15, formula: 0.189e-15 }, // s03: C_M = 270 fF, kT/C of a read, 16 channels
  pre: { simulated: 0.189e-15, formula: 0.192e-15 }, // s20 a) CDAC kT/C
  comp: { simulated: 0.396e-15, formula: 0.395e-15, vn: 45e-6 }, // s20 b) comparator 45 uV
};

const c = design(createValues(), { weightMode: 'custom', customWeights: W_DESIGN });
const line = (id) => c.budget.lines.find((l) => l.id === id);
const within = (a, b, tol = 0.05) => Math.abs(a / b - 1) <= tol;

test('defaults: 12 decisions, C M 270.4 fF, comparator noise 100 uV', () => {
  assert.equal(c.d.decisions, 12);
  assert.ok(Math.abs(c.d.cm - 270.4e-15) < 1e-19);
  assert.ok(Math.abs(c.P.compNoise - 100e-6) < 1e-12);
});

for (const id of ['samp', 'pre']) {
  test(`${id} line within 5 % of MATLAB (simulated and formula)`, () => {
    const s = line(id).sigma;
    assert.ok(within(s, MATLAB[id].simulated), `${id}: ${s} against ${MATLAB[id].simulated}`);
    assert.ok(within(s, MATLAB[id].formula), `${id}: ${s} against ${MATLAB[id].formula}`);
  });
}

test('comparator line within 5 % of MATLAB step 20, scaled to its 45 uV', () => {
  const s = (line('comp').sigma / c.P.compNoise) * MATLAB.comp.vn;
  assert.ok(within(s, MATLAB.comp.simulated), `${s} against ${MATLAB.comp.simulated}`);
  assert.ok(within(s, MATLAB.comp.formula), `${s} against ${MATLAB.comp.formula}`);
});

test('groups: noise and tones are totalled, the lines not set are not', () => {
  const b = c.budget;
  const rss = (g) => Math.sqrt(b.lines.filter((l) => l.group === g).reduce((a, l) => a + l.sigma ** 2, 0));
  assert.ok(Math.abs(b.noise - rss('noise')) < 1e-24);
  assert.ok(Math.abs(b.tones - rss('tones')) < 1e-24);
  assert.ok(Math.abs(b.total - Math.hypot(b.noise, b.tones)) < 1e-24);
  assert.ok(b.enobNoise > b.enob, 'tones lower the ENOB an FFT measures');
  for (const id of ['swn', 'jit', 'tchg']) assert.equal(line(id).group, 'notset', id);
  for (const id of ['slot', 'cell']) assert.equal(line(id).group, 'tones', id);
  assert.equal(b.ok, undefined, 'no verdict: no ENOB target is set');
});

test('the reservoir refill line follows T CHG, not a share of the period', () => {
  assert.ok(Math.abs(c.P.tChg - 12.5e-9) < 1e-15);
  const v = createValues();
  v.find((x) => x.id === 'tChg').value = 25;
  const c2 = design(v, { weightMode: 'custom', customWeights: W_DESIGN });
  assert.ok(within(c2.budget.lines.find((l) => l.id === 'tchg').sigma, line('tchg').sigma / 2, 1e-9));
});

test('output word: 12-bit raw by default; a 10-bit word adds rounding', () => {
  assert.equal(c.P.outBits, 12);
  const v = createValues();
  v.find((x) => x.id === 'outWord').value = '10-bit word';
  const c2 = design(v, { weightMode: 'custom', customWeights: W_DESIGN });
  assert.equal(c2.P.outBits, 10);
  assert.ok(c2.budget.lines.find((l) => l.id === 'round').sigma > line('round').sigma);
});

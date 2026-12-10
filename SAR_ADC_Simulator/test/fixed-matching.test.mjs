// Matching values are fixed (10 Dec): the foundry silicon figures and the measured fm4m1 area, not changeable in the workbench.
import test from 'node:test';
import assert from 'node:assert/strict';
import { createValues } from '../src/workbench/values.js';
import { design } from '../src/workbench/design.js';
import { W_DESIGN } from '../src/workbench/weights.js';
import { store, setValue } from '../src/workbench/store.js';

const ui = { weightMode: 'custom', customWeights: W_DESIGN };
const withCase = (c) => { const v = createValues(); v.find((x) => x.id === 'momCase').value = c; return design(v, ui); };

test('A C: MIM 0.050, MOM fm4m1 0.034 baseline and 0.101 worst case per sqrt fF (MATLAB zaan_constants)', () => {
  const w = withCase('foundry worst case');
  assert.ok(Math.abs(w.P.aCMem / 100 - 0.050) < 2e-4, `MIM ${w.P.aCMem / 100}`);
  assert.ok(Math.abs(w.P.aC / 100 - 0.1011) < 2e-4, `MOM worst ${w.P.aC / 100}`);
  assert.ok(Math.abs(withCase('foundry baseline').P.aC / 100 - 0.0337) < 2e-4);
  assert.deepEqual(createValues().find((x) => x.id === 'momCase').options, ['foundry baseline', 'foundry worst case']);
});

test('the matching values are locked: setValue leaves them as they are', () => {
  for (const id of ['pairSigma', 'density', 'momDensity', 'aMom']) {
    const v = store.values.find((x) => x.id === id);
    assert.ok(v.locked, id);
    const before = v.value;
    setValue(id, before * 2);
    assert.equal(v.value, before, id);
  }
});

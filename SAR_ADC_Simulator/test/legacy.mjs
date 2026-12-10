// The values of the audits (Nov 2026, before the review of 18 Nov): alpha 0.40, C M 112 fF,
// read slots calibrated, no extra cell charge, settling and decision margin that do not bind.
// Tests that check audited numbers use these, so the audited physics stays checked
// while the workbench starts from the owner's decisions (alpha 1, C M 280 fF, w design).
import { createValues } from '../src/workbench/values.js';

// Defaults that changed on 9 Dec (measured fm4m1 data, own Cadence delays, 4 LSB per unit, 7.6 tau, 12b list).
// Tests that check numbers taken at the earlier defaults pin these, so the formulas stay checked.
// pairSigma 1.193 % is the PDK figure 0.0499 µm used until 10 Dec (now the foundry silicon figure 0.05 µm, fixed).
export const PRE_9_DEC = { pairSigma: 1.193, cm: 280, momCase: 'foundry baseline', momDensity: 0.25, cuMin: 35, lsbPerUnit: 8, nTau: 3.7, t1Dec: 366, t2Down: 736, t3Reset: 263, t4Up: 783, t5Blue: 511, tOver: 0.57, kSlow: 1.4 };
export const W_PRE_9_DEC = '200, 160, 80, 40, 16, 16, 8, 4, 2, 1, 1';

export const LEGACY = { ...PRE_9_DEC, capCdac: 'MIM', alpha: 0.4, cm: 112, slotCal: 'calibrated', cellQ: 0, nTau: 10, decMargin: 0, gainMargin: 0 };

export function pre9DecValues() {
  const v = createValues();
  for (const [id, x] of Object.entries(PRE_9_DEC)) v.find((q) => q.id === id).value = x;
  return v;
}

export function legacyValues() {
  const v = createValues();
  for (const [id, x] of Object.entries(LEGACY)) v.find((q) => q.id === id).value = x;
  return v;
}

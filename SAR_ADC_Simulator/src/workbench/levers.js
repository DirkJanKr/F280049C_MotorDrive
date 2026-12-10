// Levers (review of 2 Dec): settings that could move the whole design a lot for little cost.
// Each lever changes values, the weights or the loop times by one sensible step; the whole model runs again.

import { design } from './design.js';
import { powerEstimate } from './pages/power.js';
import { energyFor } from './pages/comparator.js';
import { asyncCycle } from '../zaan/model/timingBudget.js';
import { builderConstants, stepWaits } from '../zaan/model/weightBuilder.js';

export const LEVERS = [
  { id: 'out10', cls: 'free', name: 'Output 12-bit raw → 10-bit word', set: { outWord: '10-bit word' }, cost: 'saves two output bits; costs ENOB', who: 'U: output word not decided (10 Dec)', why: 'the calibrated sum is rounded a second time' },
  { id: 'slot', cls: 'free', name: 'Read-slot gain calibration', set: { slotCal: 'calibrated' }, cost: 'one gain per read slot in the LUT', who: 'U: open decision', why: 'removes the gain tones of the memory cells' },
  { id: 'offTx', cls: 'free', name: 'Offset comparison during transmit only', set: { offsetSlot: 'during transmit only' }, cost: 'offset tracked between lines, not every sample', who: 'U: 23 Nov chose every conversion', why: 'one comparison less per conversion' },
  { id: 'vosRelax', cls: 'free', name: 'Offset after calibration 0.15 → 1 mV', set: { vosCal: 1 }, enob: false, cost: 'a coarser offset loop', who: 'U', why: 'the redundancy still covers it' },
  { id: 'gates', cls: 'small', name: 'Clock path with fewer gates', timing: (P) => ({ t2Down: 0.75 * P.t2Down, t4Up: 0.75 * P.t4Up }), cost: 'custom gate, own sizing; −25 % is an estimate (A)', who: 'design: Cadence E3, E4', why: 'numbers 2 and 4 are most of the bit cycle' },
  { id: 'noise', cls: 'small', name: 'Comparator noise 100 → 50 µV rms', set: { compNoise: 0.05 }, cost: 'four times the comparator energy', who: 'U: noise target open', why: 'noise² ∝ 1 / C Di' },
  { id: 'halfStep', cls: 'small', name: 'One more halving step (13 decisions)', weights: '200, 160, 80, 40, 16, 16, 8, 4, 2, 1, 0.5, 0.5', cost: 'one more bit cycle', who: 'U: 12 or 13 decisions open; list on the Redundancy page', why: 'smallest step ½ LSB: less quantisation' },
  { id: 'compFast', cls: 'medium', name: 'Comparator 30 % faster (1 and 3)', timing: (P) => ({ t1Dec: 0.7 * P.t1Dec, t3Reset: 0.7 * P.t3Reset }), cost: 'more current at the same noise (τ = C / g m)', who: 'design: comparator', why: 'numbers 1 and 3 shorter' },
  { id: 'swing', cls: 'medium', name: 'Input swing 1.0 → 1.2 V p-p', set: { fullScale: 1.2 }, cost: 'the front end must swing 20 % more', who: 'A: working figure', why: 'more signal against the same noise' },
  { id: 'cm400', cls: 'medium', name: 'C M 280 → 400 fF', set: { cm: 400 }, cost: 'memory area + 43 %, more drive', who: 'U: start value', why: 'less kT/C, smaller gain tones' },
  { id: 'memMom', cls: 'large', name: 'Memory cells in MOM', set: { capMem: 'MOM' }, cost: 'memory area × 4', who: 'U: 27 Nov chose MIM', why: 'better matching: smaller tones' },
];

export const RISKS = [
  { id: 'worst', name: 'MOM worst case turns out true', set: { momCase: 'foundry worst case' } },
  { id: 'cpar', name: 'Node parasitic 0 → 500 fF (not extracted yet)', set: { cpar: 500 } },
  { id: 'noiseHigh', name: 'Comparator noise ends at 200 µV rms', set: { compNoise: 0.2 } },
  { id: 'slowHarsh', name: 'Slow corner × 1.6 instead of × 1.4', set: { kSlow: 1.6 } },
];

/** What a lever is judged by. over: overrides of the loop times. */
export function metrics(ctx, over = {}) {
  const { d } = ctx;
  const P = { ...ctx.P, ...over };
  const extra = P.offsetCmp ? 1 : 0;
  const cyc = (k) => asyncCycle({ t1: P.t1Dec, t2: P.t2Down, t3: P.t3Reset, t4: P.t4Up, t5: P.t5Blue, over: P.tOver, period: 1 / P.fs, k, offsetCmp: P.offsetCmp });
  const ws = stepWaits(d.weights, { vos: P.vosCal, dMargin: P.decMargin, lastErr: P.lastSettle, minWait: P.minWait }, builderConstants(P, d));
  const T = 1 / P.fs;
  const n = d.decisions + extra;
  return {
    enob: ctx.budget.enob,
    aim: P.enobAim,
    decisions: d.decisions,
    cycle: cyc(1).cycle,
    clockShare: (P.t2Down + P.t4Up) / (P.t1Dec + P.t2Down + P.t3Reset + P.t4Up),
    needTyp: (T - P.tOver) / n,
    needSlow: (T / P.kSlow - P.tOver) / n,
    convTyp: cyc(1).conversion(d.decisions),
    convSlow: cyc(P.kSlow).conversion(d.decisions),
    period: T,
    roomOk: ws.every((x) => x.n !== null),
    area: ctx.areaTotal,
    power: powerEstimate(P, d).total,
    energy: energyFor(P, P.compNoise).e,
  };
}

function run(values, ui, levers) {
  const v = values.map((x) => ({ ...x }));
  let w = null;
  const over = (P) => Object.assign({}, ...levers.map((L) => (L.timing ? L.timing(P) : {})));
  for (const L of levers) {
    for (const [id, val] of Object.entries(L.set || {})) { const q = v.find((y) => y.id === id); if (q) q.value = val; }
    if (L.weights) w = L.weights;
  }
  const ctx = design(v, w ? { ...ui, weightMode: 'custom', customWeights: w } : ui);
  return metrics(ctx, over(ctx.P));
}

const delta = (m, m0, L) => ({ enob: L.enob === false ? null : m.enob - m0.enob, convTyp: m.convTyp - m0.convTyp, convSlow: m.convSlow - m0.convSlow, area: m.area / m0.area - 1, power: m.power / m0.power - 1, energy: m.energy / m0.energy });

/** Every lever and risk against the design as it is now, and the cheapest set that closes each gap. */
export function runLevers(values, ui) {
  const base = run(values, ui, []);
  const rows = LEVERS.map((L) => { const m = run(values, ui, [L]); return { ...L, m, d: delta(m, base, L) }; });
  const risks = RISKS.map((L) => { const m = run(values, ui, [L]); return { ...L, m, d: delta(m, base, L) }; });
  const cheap = rows.filter((r) => r.cls === 'free' || r.cls === 'small');
  const forEnob = cheap.filter((r) => r.d.enob > 0.02 && r.d.convTyp <= 1e-12).sort((a, b) => b.d.enob - a.d.enob).slice(0, 2);
  const forTime = cheap.filter((r) => r.d.convTyp < -1e-12 && (r.d.enob ?? 0) > -0.02).sort((a, b) => a.d.convTyp - b.d.convTyp).slice(0, 2);
  return { base, rows, risks, forEnob, forTime, withEnob: run(values, ui, forEnob), withTime: run(values, ui, forTime) };
}

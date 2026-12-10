// Noise budget in the charge domain, as is usual for a charge-sharing SAR ADC.
// Every noise source is referred to the differential charge on the summing node
// at the start of the conversion, where the input is Q in = N · CM · V in.
// One LSB of input is Q LSB = 2 · VREF · Cu / (LSB per unit). Lines add in power.

import { K_B } from '../zaan/model/noise.js';

export const Q_E = 1.602176634e-19;

/** Charge noise a full-scale sine allows for a given ENOB: σQ = Q sig,rms / 10^((6.02 ENOB + 1.76) / 20). */
export function allowedCharge(d, enob) {
  const qSigRms = d.qFs / 2 / Math.SQRT2;
  return qSigRms / 10 ** ((6.02 * enob + 1.76) / 20);
}

/** ENOB from a total charge noise, for a full-scale sine. */
export function enobFromCharge(d, sigmaQ) {
  const qSigRms = d.qFs / 2 / Math.SQRT2;
  const sndr = 20 * Math.log10(qSigRms / sigmaQ);
  return { sndr, enob: (sndr - 1.76) / 6.02 };
}

/** Comparator noise referred to charge at decision i: σQ = C node,i · vn. */
export function comparatorCharge(P, d, i) {
  return d.cNode[i] * P.compNoise;
}

/**
 * Offset at decision i as charge, in LSB. Only the difference from the last decision
 * uses up tolerance; the common part shifts every code the same way.
 */
export function offsetLsb(d, vos, i) {
  const last = d.cNode[d.decisions - 1];
  return { total: (vos * d.cNode[i]) / d.qLsb, differential: (vos * (last - d.cNode[i])) / d.qLsb };
}

/**
 * CDAC precharge noise as differential node charge. Each step is one floating capacitor C between
 * node + and node −; when its precharge switches open it keeps a plate charge error with variance kT C.
 * That error enters node + and node − with opposite sign, so the differential charge sees 2× it:
 * variance 4 kT C. A halving step also opens the switch between the two halves (series C u / 2): 4 kT C u / 2.
 */
export function prechargeCharge(P, d) {
  const kT = K_B * P.temperature;
  const halves = d.steps.filter((s) => s.kind === 'half').length;
  return Math.sqrt(4 * kT * d.cdac + halves * 4 * kT * (P.cu / 2));
}

/**
 * The three groups of the budget. Only noise and tones are totalled:
 * noise is random from sample to sample; tones come from the memory cells, which repeat every M samples
 * (M = memory cells per channel), so they are spurs in an FFT; lines not set are shown with an estimate
 * but are in no total until they are simulated or decided.
 */
export const GROUPS = {
  noise: 'Noise',
  tones: 'Tones (spurs, repeat every M samples)',
  notset: 'Not set (shown, in no total)',
};

/**
 * The lines in charge. res: the parts left after calibration in LSB rms
 * ({ sar, round, lut }, simulated or estimated). split = false joins them in one line.
 */
export function chargeLines(P, d, { arrayGain = true, res = null, split = true, method = '' } = {}) {
  const kT = K_B * P.temperature;
  const N = P.channels;
  const cellOne = Math.sqrt(2 * kT * d.cm);
  const fJ = P.f0 * (1 + P.fbw / 2);
  const vrms = P.fullScale / 2 / Math.SQRT2;
  const r = res || { sar: Math.min(...d.weights) / Math.sqrt(12), round: 2 ** -Math.max(0, Math.round((P.outBits ?? P.bits) - P.bits)) / Math.sqrt(12), lut: 0 };
  const ob = Math.round(P.outBits ?? P.bits);
  const word = ob > P.bits ? `${ob}-bit raw out` : `${ob}-bit word`;
  const q = split
    ? [
        { id: 'sar', label: `Quantisation by the smallest step (${Number(Math.min(...d.weights).toPrecision(3))} LSB)`, sigma: r.sar * d.qLsb, simulated: !!res },
        { id: 'round', label: `Rounding to the output (${word})`, sigma: r.round * d.qLsb, simulated: !!res },
        { id: 'lut', label: `LUT weight error${method ? `, ${method}` : ''}`, sigma: r.lut * d.qLsb, simulated: !!res },
      ]
    : [{ id: 'quant', label: `Quantisation, rounding (${word}) and LUT error`, sigma: Math.sqrt(r.sar ** 2 + r.round ** 2 + r.lut ** 2) * d.qLsb, simulated: !!res }];
  const lines = [
    ...q.map((l) => ({ ...l, group: 'noise' })),
    { id: 'comp', group: 'noise', label: 'Comparator noise at the last decision', sigma: comparatorCharge(P, d, d.decisions - 1), perChannel: false },
    { id: 'samp', group: 'noise', label: 'kT/C of the memory cells', sigma: arrayGain ? Math.sqrt(N) * cellOne : N * cellOne, perChannel: true },
    { id: 'pre', group: 'noise', label: 'CDAC precharge kT/C', sigma: prechargeCharge(P, d), perChannel: false },
    // Rabuske 2017, eq. 4.38 and 4.42 with the PDK matching: gain differs per read slot; zero when calibrated per slot.
    // N fresh cells on each side; only their common part (e p + e n) / 2 changes the gain, so sigma G = sigma(C M) / sqrt(2 N).
    // The difference between the sides is second order (eq. 4.30, 4.33).
    { id: 'slot', group: 'tones', label: `Read-slot gain variation${P.slotCal ? ' (calibrated)' : ', at full scale'}`, sigma: P.slotCal ? 0 : ((P.aCMem / 100 / Math.sqrt(d.cm * 1e15) / Math.sqrt(2 * N)) * d.qFs) / 2 / Math.SQRT2, perChannel: false },
    // MATLAB step 2c: extra charge per memory cell from switch injection; a cell is read in M - 1 of M slots,
    // so N cells give sigma sqrt(N (M - 1) / M). Placeholder until a Cadence Monte Carlo of the cell switch.
    { id: 'cell', group: 'tones', label: 'Extra charge per memory cell (placeholder, to simulate)', sigma: (P.cellQ || 0) * Math.sqrt((N * (P.memCells - 1)) / P.memCells), perChannel: true },
    // backlog 7, MATLAB step 4: switch thermal noise while the steps are connected, about sqrt(2 kT C node) at the last decision.
    // Upper-bound estimate (Rabuske p. 99 names it, no formula); needs a Cadence noise run of the switched CDAC with the comparator.
    { id: 'swn', group: 'notset', label: 'Switch noise during the conversion (estimate, upper bound)', sigma: Math.sqrt(2 * kT * d.cNode[d.decisions - 1]), perChannel: false },
    { id: 'jit', group: 'notset', label: 'Sampling clock jitter', sigma: N * d.cm * 2 * Math.PI * fJ * P.jitter * vrms, perChannel: false },
    // Guo 2024 reservoir (p. 2607, Fig. 4(b)): refilled for a fixed T CHG. Chen's form (p. 3056) with T CHG in place of T int:
    // sigma_Q = (sigma_t / T CHG) Q FS / (2 sqrt 2). It holds only while the refill has not settled; a settled refill removes it.
    { id: 'tchg', group: 'notset', label: 'Jitter on the reservoir refill time T CHG (Guo 2024)', sigma: P.tChg ? ((P.jitter / P.tChg) * d.qFs) / 2 / Math.SQRT2 : 0, perChannel: false },
  ];
  return lines;
}

const rss = (ls) => Math.sqrt(ls.reduce((a, l) => a + l.sigma ** 2, 0));

/**
 * Full budget: lines with their size in LSB, the totals per group and two ENOBs.
 * enobNoise: the noise group only. enob: noise and tones, what an FFT of a full-scale sine measures.
 * No target and no verdict: no ENOB target is set (18 Nov).
 */
export function chargeBudget(P, d, opts = {}) {
  const lines = chargeLines(P, d, opts);
  const noise = rss(lines.filter((l) => l.group === 'noise'));
  const tones = rss(lines.filter((l) => l.group === 'tones'));
  const total = Math.hypot(noise, tones);
  for (const l of lines) {
    l.lsb = l.sigma / d.qLsb;
    l.power = l.group === 'notset' ? null : (l.sigma / total) ** 2 * 100;
    // counted lines: the ENOB (noise and tones) without this line; lines not set: the ENOB if it were added
    l.enobWithout = l.group === 'notset' ? null : enobFromCharge(d, Math.sqrt(Math.max(total ** 2 - l.sigma ** 2, 1e-60))).enob;
    l.enobWith = l.group === 'notset' ? enobFromCharge(d, Math.hypot(total, l.sigma)).enob : null;
  }
  const n = enobFromCharge(d, noise);
  const e = enobFromCharge(d, total);
  return {
    lines, noise, tones, total, sndrNoise: n.sndr, enobNoise: n.enob, sndr: e.sndr, enob: e.enob,
    arrayGainDb: 10 * Math.log10(P.channels), arrayGain: opts.arrayGain !== false,
  };
}

/**
 * What each decision needs from its tolerance, in LSB:
 * mismatch: 3σ of the tolerance itself, from the step and all later steps;
 * offset: the part of the comparator offset that differs from the last decision;
 * noise: 3σ of the comparator noise referred to charge at that decision (shown, but not in
 * the check: noise that is not repaired appears as output noise and is in the noise budget).
 * settling: the part of the step before that has not arrived, eps w(k-1), eps = e^(-n tau).
 * Check (Zaan MATLAB steps 7a and 7c, proven by simulation): mismatch + offset + settling + margin <= tolerance.
 * A decision without tolerance passes its error straight to the output (7c): there it must stay below ½ LSB.
 * allow: what mismatch, offset and the margin leave of the tolerance, the error the settling may have.
 */
export function toleranceNeeds(P, d, sigmaU) {
  const n = d.decisions;
  const eps = Math.exp(-(P.nTau ?? 4.6));
  const m = P.decMargin ?? 0;
  const sw = d.steps.map((st, i) => (st.kind === 'cap' || st.kind === 'small' ? (d.weights[i] * sigmaU) / Math.sqrt(st.units) : (d.weights[i] * sigmaU) / Math.SQRT2));
  const rows = [];
  for (let i = 0; i < n; i++) {
    let v = 0;
    for (let j = i; j < sw.length; j++) v += sw[j] ** 2;
    const mismatch = 3 * Math.sqrt(v);
    const off = offsetLsb(d, P.vosCal, i).differential;
    const offRaw = offsetLsb(d, P.vos, i).differential;
    const noise = (3 * comparatorCharge(P, d, i)) / d.qLsb;
    const settling = i > 0 ? eps * d.weights[i - 1] : 0;
    const need = mismatch + Math.abs(off) + settling;
    const allow = Math.max(0, d.tol[i] - mismatch - Math.abs(off) - m);
    rows.push({ i, have: d.tol[i], mismatch, offset: Math.abs(off), offsetRaw: Math.abs(offRaw), noise, settling, need, allow, margin: m, last: i === n - 1, ok: i === n - 1 || (d.tol[i] > 0 ? need + m <= d.tol[i] + 1e-9 : need <= 0.5 + 1e-9) });
  }
  return rows;
}

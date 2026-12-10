// Everything the pages show, computed once from the current values.
// The physics comes from src/zaan/model; nothing is re-implemented here.

import { designCdac, binaryMatchingCu, chargeBalance, binarySteps } from '../zaan/model/cdac.js';
import { receiveDelays, cellsNeeded, worstPhaseError, quantise } from '../zaan/model/beamformer.js';
import { quantNoise } from '../zaan/model/noise.js';
import { chargeBudget, toleranceNeeds } from './budget.js';
import { runChecks } from './checks.js';
import { residualParts } from './residual.js';
import { comparatorTau, conversionTimes, settlingTimes } from '../zaan/model/timing.js';
import { drawChip, convert, combine, designWeights } from '../zaan/model/chargeSar.js';
import { rampLinearity } from '../zaan/model/analysis.js';
import { testChip } from '../zaan/model/testbench.js';
import { buildSteps } from '../zaan/model/steps.js';
import { createRng } from '../model/rng.js';
import { stepsFor } from './weights.js';

// The foundry gives the MIM pair mismatch as 0.05 µm / √(W L) (silicon based, 9 Dec). pairSigma is that figure for a 35 fF capacitor at
// 2 fF/µm² (source of pairSigma in values.js), so these two numbers belong to the figure, not to the design.
const PAIR_AT = { cFf: 35, density: 2e-3 };

/**
 * Mismatch coefficient A C [% √fF] of one capacitor: σ(C) = A C / √(C / 1 fF).
 * The pair figure scales with the area W L = C / density, so at another density the same capacitance matches differently.
 */
export function mismatchCoefficient(pairSigma, density) {
  return (pairSigma / Math.SQRT2) * Math.sqrt(PAIR_AT.cFf * (density / PAIR_AT.density)) * 100;
}

/** MOM A C [% per sqrt fF]: the 27 Nov stand-in, or the foundry advice of 2 Dec: the MIM pair coefficient per area at the MOM density (baseline), three times that (worst case). */
export function momCoefficient(mode, standIn, pairSigma, momDensity) {
  if (mode === 'foundry baseline') return mismatchCoefficient(pairSigma, momDensity);
  if (mode === 'foundry worst case') return 3 * mismatchCoefficient(pairSigma, momDensity);
  return standIn * 100;
}

export function siOf(values, id) {
  const x = values.find((q) => q.id === id);
  if (!x) return null;
  if (x.kind === 'choice') return x.value;
  return x.value === null || x.value === '' || !Number.isFinite(Number(x.value)) ? null : Number(x.value) * x.si;
}

export function modelParams(values) {
  const g = (id) => siOf(values, id);
  const pair = g('pairSigma');
  // D: alpha is the input (11 Nov); V_REF = alpha V_in,max / 2 and C_u follow through the charge balance (Chen 2018 eq. 3)
  const bal = chargeBalance({ channels: g('channels'), fullScale: g('fullScale'), bits: g('bits'), cm: g('cm'), alpha: g('alpha'), lsbPerUnit: g('lsbPerUnit') });
  return {
    cmIn: g('cm'), alphaIn: g('alpha'), cdacBalance: bal.cdac, cpar: g('cpar') || 0, slotCal: g('slotCal') !== 'not calibrated',
    fs: g('fs'), f0: g('f0'), fbw: g('fbw'), fullScale: g('fullScale'), bits: g('bits'), outBits: g('outWord') === '10-bit word' ? 10 : 12, calMethod: g('calMethod'), enobAim: g('enobAim'), rawDecisions: g('rawDecisions'),
    channels: g('channels'), pitch: g('pitch'), steer: g('steer'), focus: g('rxFocus') ?? Infinity, delayStep: g('delayStep'), c: g('c'), memCells: g('memCells'),
    vref: bal.vref, cu: bal.cu, density: g('density'), aC: g('capCdac') === 'MOM' ? momCoefficient(g('momCase'), g('aMom'), pair, g('density') * g('momDensity')) : mismatchCoefficient(pair, g('density')), aCMem: g('capMem') === 'MOM' ? momCoefficient(g('momCase'), g('aMom'), pair, g('density') * g('momDensity')) : mismatchCoefficient(pair, g('density')), densityCdac: g('density') * (g('capCdac') === 'MOM' ? g('momDensity') : 1), densityMem: g('density') * (g('capMem') === 'MOM' ? g('momDensity') : 1), routing: g('routing'), cuMin: g('cuMin'),
    radix: g('radix'), topUnits: g('topUnits'), lsbPerUnit: g('lsbPerUnit'), halvings: g('halvings'), halvingOn: g('halvingOn'),
    vos: g('vos'), vosCal: g('vosCal'), compNoise: g('compNoise'), nTau: g('nTau'), minWait: g('minWait') ?? 0, lastSettle: g('lastSettle') ?? 0.1, gainMargin: g('gainMargin') ?? 0, decMargin: g('decMargin') ?? 0, cellQ: g('cellQ') ?? 0, tComp: g('tComp'), tauReg: g('tauReg'), kick: g('kick'), vinCm: g('vinCm'), calRange: g('calRange'), ibias: g('ibias'), gmId: g('gmId'), cload: g('cload'), vfinal: g('vfinal'),
    iqTaps: g('iqTaps'), iqDecim: g('iqDecim'), iqCut: g('iqCut'), iqTest: g('iqTest'), ron: g('ron'), swMode: g('swSize') === 'one pair per unit capacitor' ? 'unit' : 'same', tSample: g('tSample'), tauDac: g('tauDac'), tLogic: g('tLogic'), temperature: g('temperature'), jitter: g('jitter'), chips: g('chips'), seed: g('seed'),
    tIntShare: g('tIntShare'), tChg: g('tChg'), rsvRatio: g('rsvRatio'), vdd: g('vdd'), chipW: g('chipW'), chipH: g('chipH'),
    momCase: g('momCase'), t1Dec: g('t1Dec'), t2Down: g('t2Down'), t3Reset: g('t3Reset'), t4Up: g('t4Up'), t5Blue: g('t5Blue'), tOver: g('tOver'), kSlow: g('kSlow'), ronW: g('ronW'), offsetCmp: g('offsetSlot') !== 'during transmit only',
  };
}

const RES_CHIPS = 4;

/** DNL and INL from a ramp of 16 samples per code without comparator noise (offset included). */
function linearity(chip, d, P, cal) {
  const dec = [];
  for (let j = 0; j < d.codes * 16; j++) dec.push(convert(chip, d, (j + 0.5) / 16 - d.codes / 2, { vos: P.vosCal }));
  return { raw: rampLinearity(dec.map((x) => combine(x, designWeights(d), d.codes)), d.codes), cal: rampLinearity(dec.map((x) => combine(x, cal, d.codes)), d.codes) };
}

const cache = new Map();
function memo(key, fn) {
  if (cache.has(key)) return cache.get(key);
  const v = fn();
  if (cache.size > 40) cache.clear();
  cache.set(key, v);
  return v;
}

/** Steps of the design, or the generated default when the typed list is invalid. */
export function design(values, ui) {
  const P = modelParams(values);
  const s = stepsFor(P, ui);
  const steps = s.steps || buildSteps({ topUnits: P.topUnits, radix: P.radix, halvings: P.halvings, halvingOn: true });
  const tw = 1 / P.fs;
  const plane = receiveDelays({ N: P.channels, pitch: P.pitch, theta: Math.abs(P.steer), F: Infinity, c: P.c });
  const tauMax = Math.max(...plane.tau);
  const need = cellsNeeded(tauMax, P.delayStep, tw);
  const d = designCdac(P, P.memCells, steps);
  const delays = receiveDelays({ N: P.channels, pitch: P.pitch, theta: P.steer, F: P.focus, c: P.c });
  const qd = quantise(delays.tau, P.delayStep);
  const halfSteps = qd.map((x) => Math.round(x / (tw / 2)) % 2);
  // one simulated chip: calibration and the error left after it.
  // The key holds everything the chip and its tests read: the node capacitance (C par, N, C M), the LSB charge and the output bits included.
  const key = JSON.stringify([d.weights, steps.map((x) => x.kind), P.cu, P.aC, P.seed, P.vosCal, P.vref, P.bits, P.fullScale, P.compNoise, d.qLsb, d.cNode, P.outBits]);
  const vrms = P.fullScale / 2 / Math.SQRT2;
  const q = quantNoise(P);
  // rms error of a sine at -0.5 dBFS from its SNDR, in volts at the input
  const errV = (sndr) => (vrms * 10 ** (-0.5 / 20)) / 10 ** (sndr / 20);
  const sim = memo(key, () => {
    const rng = createRng(P.seed);
    const chip = drawChip(d, P, rng);
    const r = testChip(chip, d, P, rng, { samplesPerCode: 2 });
    const r0 = testChip(chip, d, { ...P, compNoise: 0 }, createRng(P.seed + 9), { samplesPerCode: 2 });
    // static linearity of this chip: dense ramp, no comparator noise, so the histogram itself does not scatter
    const lin = linearity(chip, d, P, r.cal);
    return { chip, cal: r.cal, sRaw: r.sRaw, sCal: r.sCal, linRaw: lin.raw, linCal: lin.cal, sCal0: r0.sCal };
  });
  // what is left after calibration, split into its parts, averaged over a few chips
  const resKey = JSON.stringify([key, P.outBits, P.calMethod, ui.lmsMu || 7]);
  const res = memo(resKey, () => residualParts(d, P, { chips: RES_CHIPS, seed: P.seed, muExp: ui.lmsMu || 7 }));
  const method = { ideal: 'measured externally (ideal)', ls: 'on-chip least squares', lms: 'on-chip LMS' }[res.method];
  const budget = chargeBudget(P, d, { arrayGain: ui.arrayGain !== false, res, split: ui.splitRes !== false, method });
  const enob = { enob: budget.enob, sndr: budget.sndr };
  const sigmaU = P.aC / 100 / Math.sqrt(P.cu / 1e-15);
  const tolNeed = toleranceNeeds(P, d, sigmaU);
  // spare reach at the ends of the range against what shifts or scales the whole result:
  // the calibrated offset (it moves every code, Rabuske 2017 eq. 4.63) and 3 sigma of the sum of the step errors.
  // plus the gain margin (MATLAB step 7b): parasitics, C TH against C DAC, V REF accuracy scale the whole range.
  const overSpare = d.cover.reach - 2 ** (P.bits - 1);
  const overNeed = (P.vosCal * d.cNode[d.decisions - 1]) / d.qLsb + tolNeed[0].mismatch + P.gainMargin * 2 ** (P.bits - 1);
  const timing = memo(key + JSON.stringify([P.tSample, P.tauDac, P.tLogic, P.ibias, P.gmId, P.cload, P.vfinal, P.fs]), () => {
    const rng = createRng(P.seed + 1);
    const traces = [];
    for (let k = 0; k < 300; k++) {
      const x = (d.codes / 2) * 0.95 * Math.sin((2 * Math.PI * 37 * k) / 300) + (rng.uniform() - 0.5);
      const r = convert(sim.chip, d, x, { vos: P.vosCal, trace: true });
      traces.push(r.steps.slice(0, d.decisions).map((st) => st.v + P.vosCal));
    }
    return conversionTimes(P, d, traces);
  });
  const memArea = (d.memCaps * d.cm * P.routing) / P.densityMem;
  const cdacArea = (d.cdac * P.routing) / P.densityCdac;
  const smallest = Math.min(...steps.map((st) => (st.kind === 'cap' || st.kind === 'small' ? st.units * P.cu : P.cu)));
  const ctx = {
    P, steps, stepsError: s.error, d, tw, tauMax, need, delays, qd, halfSteps, sim, res, budget, enob, timing, vrms, tolNeed, overSpare, overNeed,
    tauC: comparatorTau(P), settle: settlingTimes(d, P.tauDac), phaseErr: worstPhaseError(P.f0, P.delayStep),
    memArea, cdacArea, areaTotal: memArea + cdacArea, chipArea: P.chipW * P.chipH, smallest, binCu: binaryMatchingCu(P).cu,
    sigmaU, lambda: P.c / P.f0, ui,
    // the binary CDAC of the charge balance, for the Charge balance page
    dBin: designCdac(P, P.memCells, binarySteps(P.bits, P.lsbPerUnit)),
  };
  ctx.checks = runChecks(ctx);
  return ctx;
}

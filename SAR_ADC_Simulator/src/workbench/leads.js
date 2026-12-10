// The lead of every page: the one question the page answers and the number that answers it.
// Display only: every number here is read from the design context or from the page itself,
// nothing is calculated that the pages do not already calculate.

import { NAME } from './names.js';
import { eng, num, esc } from './kit.js';
import { absorbedOffset } from './pages/offset.js';
import { offsetLimit } from './pages/comparator.js';
import { mainCase, bitCycle } from './pages/timing.js';
import { NOW } from './progress.js';

const NOW_T = NOW.title;

/** The first readout the page drew, as [value, note]: for pages whose key number lives on the page. */
const firstReadout = (id) => () => {
  const ro = document.querySelector(`${id ? `#${id} ` : '#main '}.ro`);
  if (!ro) return null;
  const k = ro.querySelector('.rk')?.textContent || '';
  return [ro.querySelector('.rv')?.textContent || '', k];
};

const LEADS = {
  progress: { q: 'Where am I in the design, and what comes next?', a: () => [NOW_T, 'the step on the critical path; why it is now: see below'] },
  comparator: { q: 'What does the system ask of the comparator?', a: firstReadout('cpRo') },
  system: { q: 'What ENOB does the design reach?', a: (c) => [`${num(c.budget.enob, 2)} bit`, `noise + tones, what an FFT measures; noise only ${num(c.budget.enobNoise, 2)} bit; no target set`] },
  balance: { q: 'Which reference voltage and CDAC follow from C M and alpha?', a: (c) => [`V REF = ${eng(c.P.vref, 'V')}`, `${NAME.cdacBalance} ${eng(c.P.cdacBalance, 'F')}, ${NAME.alphaIn} ${num(c.P.alphaIn, 2)} (Chen 2018 eq. 3, Rabuske 2017 eq. 4.58)`] },
  budget: {
    q: 'Which noise source limits the ENOB?',
    a: (c) => {
      const top = c.budget.lines.filter((l) => l.group !== 'notset').sort((x, y) => y.power - x.power)[0];
      return [`${num(top.power, 0)} %`, `of noise + tones: ${top.label.toLowerCase()}`];
    },
  },
  power: { q: 'How much power do the beamformer and converter take?', a: firstReadout('pwRo') },
  redundancy: { q: 'Which CDAC weights does every page use?', a: (c) => [`${c.d.decisions} decisions`, `weights ${c.d.weights.slice(0, 5).map((w) => num(w, 1)).join(', ')} … LSB, budget ENOB ${num(c.budget.enob, 2)} bit`] },
  sar: {
    q: 'Can the later steps repair every error, decision by decision?',
    a: (c) => {
      const k = c.checks.find((x) => x.id === 'tol');
      return k ? [k.state === 'ok' ? 'yes' : 'no', `${k.value}; ${k.limit}`] : null;
    },
  },
  levels: { q: 'How much does rounding to 10 bits cost?', a: (c) => [`${num(c.res.round, 3)} LSB rms`, `added on top of ${num(c.res.sar, 3)} LSB rms of the converter itself`] },
  matching: { q: 'Does a binary CDAC of this size match well enough?', a: (c) => [`3σ DNL ${num(3 * 2 ** (c.P.bits - 1) * (c.P.aC / 100) / Math.sqrt(c.P.cdacBalance * 1e15), 2)} LSB`, `binary needs ${eng((6 * 2 ** (c.P.bits - 1) * (c.P.aC / 100)) ** 2 * 1e-15, 'F')} for 3σ DNL below ½ LSB (2^(B−1) A C / √C DAC, MATLAB step 5)`] },
  cockpit: { q: 'Where does the design stand, and what should be confirmed next?', a: (c) => [`ENOB ${num(c.budget.enob, 2)}`, `${c.checks.filter((k) => k.state === 'bad').length} checks fail, ${c.d.decisions} decisions`] },
  tones: { q: 'How large are the tones from the memory cells, and which ones matter?', a: (c) => [`σ cap ${num(c.P.aCMem / Math.sqrt(c.d.cm * 1e15), 3)} %`, 'gain tones follow the echo; injection tones do not'] },
  why: { q: 'What does redundancy buy, now that the real matching needs it?', a: (c) => [`${c.d.decisions} decisions`, 'speed against binary, offset it absorbs, the need per decision'] },
  mismatch: { q: 'What does mismatch do to a real chip, before and after calibration?', a: firstReadout('mmro') },
  offset: { q: 'How much comparator offset can the redundancy repair?', a: (c) => [eng(offsetLimit(c), 'V'), `after calibration, with mismatch, settling and the decision margin (MATLAB 7f); the tolerance alone would allow ${eng(absorbedOffset(c.d), 'V')}`] },
  beamformer: { q: 'How many memory cells does the longest delay need?', a: (c) => [`${c.need.m} cells`, `longest delay ${eng(c.tauMax, 's')}, ${c.P.memCells} set`] },
  chen: { q: 'How does the clock sequence of Chen 2018 fit in one 25 ns period?', a: firstReadout() },
  logic: { q: 'What must the self-timed logic do for every decision?', a: () => null },
  levers: { q: 'Which settings close the gaps for the least cost?', a: (c) => { const t = bitCycle(c); return [`ENOB ${num(c.budget.enob, 2)}${c.P.enobAim == null ? '' : ` of ${num(c.P.enobAim, 2)}`}`, `and ${t.decisions} of ${c.d.decisions} decisions fit in one period at typical. Each lever below is run through the whole model.`]; } },
  timing: { q: 'How many decisions fit in one period, and how long may the CDAC settle?', a: (c) => { const t = bitCycle(c), s = bitCycle(c, true); return [`${t.decisions} / ${s.decisions}`, `decisions fit at typical / slow corner (bit cycle ${eng(t.cycle, 's')} / ${eng(s.cycle, 's')}; the CDAC settles in a window of ${eng(t.window, 's')} at typical). Numbers 1 to 5 are Wang's until your Cadence values are set.`]; } },
  reference: { q: 'How much reference charge does each conversion take? (Chen 2018 current-source scheme; Guo reservoir decided 18 Nov, not modelled here)', a: firstReadout('rfRo') },
  iq: { q: 'How much SNR is left after the IQ demodulator?', a: firstReadout() },
  values: { q: 'Which values are decided, and which are still assumptions?', a: (c, store) => [`${store.values.filter((v) => v.status === 'U').length} of ${store.values.length}`, 'values are my decision (U); the rest come from papers, derivations or assumptions'] },
  sources: {
    q: 'Where does every formula come from?',
    a: () => {
      const tags = [...document.querySelectorAll('#srcTab td b')].map((b) => b.textContent);
      return tags.length ? [`${tags.filter((t) => t !== 'own derivation').length} of ${tags.length}`, 'formulas come from literature or follow from it; the rest are own derivations that still need a source'] : null;
    },
  },
};

export function leadHtml(id, ctx, store) {
  const L = LEADS[id];
  if (!L) return '';
  let a = null;
  try {
    a = L.a(ctx, store);
  } catch {
    a = null;
  }
  return `<h2 class="lq">${esc(L.q)}</h2>${a ? `<span class="la">${esc(a[0])}</span><span class="ln">${esc(a[1])}</span>` : ''}`;
}

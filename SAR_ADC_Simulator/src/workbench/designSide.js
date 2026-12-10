// The inspector: only the values that drive this page, each with what it moves (cause and effect).
// Every other value is on the Values page. The CDAC weights are set in one place, SAR ADC > Weights.

import { group, knob, num } from './kit.js';

const BUCKET = (ui) => `<label class="chk"><input type="checkbox" id="useOff" ${ui.useOff ? 'checked' : ''}/> include the offset before calibration</label><label class="chk"><input type="checkbox" id="useNoise" ${ui.useNoise ? 'checked' : ''}/> include comparator noise</label><label class="chk"><input type="checkbox" id="useChip" ${ui.useChip ? 'checked' : ''}/> use the simulated chip (mismatch)</label>`;

const EFFECT = {
  momCase: 'worse matching → binary DNL above ½ LSB → redundancy must absorb more',
  capCdac: 'MOM: symmetric plate parasitics, less dense; MIM: denser, matching measured on silicon',
  pairSigma: 'MIM pair matching per area → sets every matching case',
  density: 'capacitance per area → area of the CDAC and the memory cells',
  momDensity: 'MOM density against MIM → MOM area, and its matching per capacitance',
  cuMin: 'smallest unit capacitor → matching of the small steps, and area',
  compNoise: 'more noise → lower ENOB; less noise → larger C Di, slower or more current',
  vosCal: 'offset left after calibration → eats tolerance at every decision',
  vos: 'raw offset → the range the calibration must cover',
  cm: 'larger C M → less kT/C noise, larger C DAC at alpha 1, more area',
  alpha: 'larger alpha → more signal at the comparator, larger V REF and reference charge',
  channels: 'more channels → more charge per sample, larger C DAC',
  fullScale: 'larger full scale → larger Q LSB',
  cpar: 'parasitic on the summing nodes → less signal at the comparator',
  enobAim: 'empty: no target set (18 Nov); a typed target only drives the yield and the comparator allowance',
  nTau: 'fewer time constants per step → shorter settling, needs more redundancy',
  gainMargin: 'margin on the total weight → overrange against gain errors',
  decMargin: 'margin per decision → safety on top of mismatch and offset',
  rawDecisions: 'raw decisions off chip → no rounding on chip',
  offsetSlot: 'every conversion → one bit cycle more per conversion',
  slotCal: 'calibrated → no gain tones of the memory cells',
  outWord: '12-bit raw out or a 10-bit word → the rounding loss',
  calMethod: 'how the weights are corrected → what is left after calibration',
  jitter: 'clock jitter → noise from timing',
  seed: 'random draw of the simulated chip',
  chips: 'how many chips the Monte Carlo draws',
  t1Dec: 'longer → longer bit cycle → fewer decisions fit',
  t2Down: 'longer → longer bit cycle, but a longer settling window',
  t3Reset: 'longer → longer bit cycle, but a longer settling window',
  t4Up: 'longer → longer bit cycle, but a longer settling window',
  t5Blue: 'longer → the switch closes later → shorter settling window',
  kSlow: 'slow corner → every delay this much longer',
  tOver: 'read, short and reset → time not left for decisions',
  ron: 'unit switch resistance → settling time; must fit the window',
  ronW: 'R on × W of your switch → the width a resistance needs',
  vinCm: 'input common mode → offset and speed of the input pair',
  kick: 'kickback charge → error on the nodes at every decision',
  vdd: 'supply → speed and swing',
  fs: 'sample rate → the period every conversion must fit',
  pitch: 'element pitch → delay per element when steering',
  steer: 'steering angle → longest delay → memory cells needed',
  delayStep: 'delay step → rounding of the beam delays',
  memCells: 'memory cells per channel → longest delay that fits',
  rxFocus: 'receive focus → delay profile',
  f0: 'centre frequency → band and tones that matter',
  fbw: 'bandwidth → band and tones that matter',
  capMem: 'memory capacitor type → tones from cell mismatch',
  cellQ: 'extra charge per cell → offset tones',
  tIntShare: 'Chen 2018 T int share; used on the Chen page only',
  tChg: 'reservoir refill time (Guo 2024) → the T CHG jitter line (not set)',
  rsvRatio: 'reservoir to CDAC ratio → reference droop',
  iqTaps: 'filter taps → selectivity', iqCut: 'filter cut-off → band kept', iqDecim: 'decimation → output rate', iqTest: 'test tone',
};

const PAGE = {
  levers: ['outWord', 'slotCal', 'offsetSlot', 't2Down', 't4Up', 'compNoise', 'fullScale', 'cm'],
  cockpit: ['momCase', 'compNoise', 'vosCal', 'cm', 'enobAim'],
  balance: ['cm', 'alpha', 'channels', 'fullScale', 'cpar'],
  budget: ['compNoise', 'vosCal', 'momCase', 'cm', 'jitter', 'tChg', 'outWord', 'calMethod'],
  power: ['cm', 'alpha', 'fs', 'vdd'],
  why: ['momCase', 'vos', 'vosCal', 'nTau'],
  redundancy: ['momCase', 'nTau', 'gainMargin', 'decMargin', 'vosCal', 'rawDecisions'],
  sar: ['vosCal', 'compNoise', 'rawDecisions'],
  levels: ['outWord', 'momCase', 'seed'],
  matching: ['momCase', 'capCdac', 'pairSigma', 'density', 'momDensity'],
  mismatch: ['momCase', 'capCdac', 'cuMin', 'chips', 'seed'],
  offset: ['vos', 'vosCal', 'alpha'],
  comparator: ['compNoise', 'vosCal', 'offsetSlot', 'vos', 't1Dec', 't3Reset', 'vinCm', 'kick'],
  beamformer: ['channels', 'pitch', 'steer', 'delayStep', 'memCells', 'rxFocus', 'f0'],
  tones: ['capMem', 'cm', 'channels', 'cellQ', 'f0', 'fbw'],
  chen: ['fs', 'channels'],
  logic: ['t1Dec', 't2Down', 't3Reset', 't4Up', 't5Blue'],
  timing: ['t1Dec', 't2Down', 't3Reset', 't4Up', 't5Blue', 'kSlow', 'tOver', 'ron', 'ronW', 'nTau'],
  reference: ['alpha', 'tChg', 'tIntShare', 'rsvRatio', 'jitter'],
  iq: ['iqTaps', 'iqCut', 'iqDecim', 'iqTest', 'f0', 'fbw'],
};

export function designSide(store, pageId) {
  const ids = PAGE[pageId];
  if (!ids) return '';
  const used = new Set();
  const w = store.ctx.d.weights;
  let h = `<p class="ks pad">Change a value and every page follows. All other values: <a href="#values">Values</a>. Weights <b>${w.slice(0, 4).map((x) => num(x, 1)).join(' ')} …</b> (${store.ctx.d.decisions} decisions): <a href="#redundancy">SAR ADC › Weights</a>.</p>`;
  for (const id of ids) {
    const v = store.values.find((x) => x.id === id);
    if (!v) continue;
    h += knob(v, used) + (EFFECT[id] ? `<p class="eff">${EFFECT[id]}</p>` : '');
  }
  if (pageId === 'sar') h += group('In the step-by-step view', BUCKET(store.ui), true);
  return h;
}

// Parameter block of the Zaan workbench, from the beamformer onward.
// Every value carries a status:
//   S  from a paper or the PDK, with the page or the expression in `source`
//   D  derived from other values; the derivation is in src/zaan/model/cdac.js and on the Charge balance page
//   A  assumption or placeholder
//   U  my own decision
// No value is decided unless it is marked U. A value that is not known is null and shown
// as an empty field; it is never filled with a guess. The status can be changed on the Values page.

export const GROUPS = {
  system: 'Converter',
  beamformer: 'Beamformer',
  balance: 'Charge balance (Chen 2018 eq. 3)',
  cdac: 'CDAC and weights',
  comparator: 'Comparator',
  timing: 'Timing (illustrative)',
  reference: 'Reference and supply',
  chip: 'Chip',
  iq: 'IQ demodulator (illustrative)',
  sim: 'Simulation',
};

export const STATUS = {
  S: 'from a paper or the PDK',
  D: 'derived',
  A: 'assumption or placeholder',
  U: 'my decision',
};

function num(id, group, label, value, unit, si, siUnit, range, status, source = '', note = '') {
  const [min, max, step] = range;
  return { id, kind: 'num', group, label, value, unit, si, siUnit, min, max, step, status, source, note };
}
function choice(id, group, label, value, options, status, source = '', note = '') {
  return { id, kind: 'choice', group, label, value, options, status, source, note };
}
/** A measured or foundry value that the workbench shows but does not let anyone change (matching, 10 Dec). */
function fixed(v) {
  return { ...v, locked: true };
}

export const SEED = [
  num('fs', 'system', 'Sample rate', 40, 'MS/s', 1e6, 'S/s', [10, 80, 1], 'A', 'working figure'),
  num('f0', 'system', 'Echo centre frequency', 10, 'MHz', 1e6, 'Hz', [5, 15, 0.5], 'A', 'Yannick'),
  num('fbw', 'system', 'Fractional bandwidth', 60, '%', 0.01, '1', [20, 100, 5], 'A', 'Yannick'),
  num('bits', 'system', 'Resolution B (2^B codes over the full scale)', 10, 'bit', 1, 'bit', [8, 12, 1], 'A', '5 Nov'),
  choice('outWord', 'system', 'Output of the combiner', '12-bit raw out', ['12-bit raw out', '10-bit word'], 'U', '10 Dec: the output word is not decided; 12-bit raw keeps what the calibrated weights resolve', 'a 10-bit word rounds the calibrated sum once more'),
  num('rawDecisions', 'system', 'Raw decisions planned', 12, '', 1, '1', [8, 16, 1], 'U', 'M = 11 or 12 steps; steps or decisions is still to confirm'),
  num('enobAim', 'system', 'ENOB target', null, 'bit', 1, 'bit', [8, 12, 0.1], 'U', 'no ENOB target is set (18 Nov); the 9.5 of 23 Oct is withdrawn', 'empty: no page judges against a target; type one in to see the yield and the comparator allowance against it'),
  num('temperature', 'system', 'Temperature', 300, 'K', 1, 'K', [250, 360, 1], 'A', 'assumed'),

  num('channels', 'beamformer', 'Channels N', 16, '', 1, '1', [4, 32, 1], 'U', 'one tile; Chen 2018 has 9'),
  num('pitch', 'beamformer', 'Element pitch', 200, 'µm', 1e-6, 'm', [50, 400, 10], 'A', 'tile design'),
  num('steer', 'beamformer', 'Steering angle', 15, '°', Math.PI / 180, 'rad', [-30, 30, 0.5], 'A', 'my MATLAB, 26 Oct', '±15° is the design range'),
  num('memCells', 'beamformer', 'Memory cells per channel', 22, '', 1, '1', [8, 128, 1], 'U', 'Chen 2018 has 8 (p. 3053)'),
  num('delayStep', 'beamformer', 'Delay step', 12.5, 'ns', 1e-9, 's', [3.125, 25, 3.125], 'U', 'my decision, 11 Nov: the inverted clock and its rising edge', 'the spec of 10 Nov says 25 ns'),
  num('cellQ', 'beamformer', 'Extra charge spread per memory cell (switch injection)', 0.16, 'fC rms', 1e-15, 'C', [0, 2, 0.01], 'A', 'MATLAB step 2c: the most a cell may have for 25 % of the quantisation noise; real value needs Cadence'),
  num('c', 'beamformer', 'Speed of sound', 1540, 'm/s', 1, 'm/s', [1450, 1600, 5], 'A', 'soft tissue'),
  num('rxFocus', 'beamformer', 'Receive focus (empty = plane wave)', null, 'mm', 1e-3, 'm', [5, 40, 0.5], 'A', 'not decided'),

  // Charge balance inputs. V_REF, C_DAC, Q_LSB and C_u follow from these (D).
  num('fullScale', 'balance', 'V in,max: peak-to-peak differential swing per channel', 1, 'V', 1, 'V', [0.4, 2, 0.05], 'A', 'working figure; Chen 2018 has 800 mV (p. 3056)'),
  num('cm', 'balance', 'Memory capacitor C M', 270.4, 'fF', 1e-15, 'F', [20, 400, 0.1], 'D', 'working value, not set (9 Dec): one fm4m1 unit moves exactly 4 LSB at alpha 1 (MATLAB zaan_constants, 7 Dec); start value 280 fF (18 Nov); Chen 2018 has 133 fF (p. 3055)'),
  num('cpar', 'balance', 'Parasitic capacitance on the summing node', 0, 'fF', 1e-15, 'F', [0, 3000, 10], 'A', 'unknown until extracted: switches and routing of all memory cells. Dilutes the signal like a lower alpha (Rabuske 2017, eq. 4.13)'),
  num('alpha', 'balance', 'alpha = C TH / (2 C DAC)', 1, '', 1, '1', [0.1, 4, 0.01], 'U', 'review 18 Nov: alpha = 1, V REF = 0.5 V; Chen 2018 has 0.40 (p. 3056); Rabuske 2016 simulates 0.5 to 3'),

  fixed(num('pairSigma', 'cdac', 'Pair mismatch σ(ΔC/C) at 35 fF and 2 fF/µm²', 1.1952, '%', 0.01, '1', [0.1, 5, 0.0001], 'S', 'foundry, 9 Dec: MIM pair coefficient 0.05 µm, silicon based; σ = 0.05 µm / √(W L), W L = 35 fF / 2 fF/µm² = 17.5 µm²', 'gives A C = 0.050 per √fF for MIM; the MOM cases use the same coefficient per area')),
  choice('capCdac', 'cdac', 'CDAC capacitor', 'MOM', ['MOM', 'MIM'], 'U', '27 Nov; 2 Dec: the far better MOM matching was the model only, not silicon (foundry)', 'MIM uses the pair figure above'),
  fixed(num('aMom', 'cdac', 'MOM stand-in A C (27 Nov, outdated)', 1.03, '% √fF', 0.01, '1', [0.1, 5, 0.01], 'A', '27 Nov stand-in, not a foundry value; no longer a case in the model, kept only so old saved designs and tests still read')),
  choice('capMem', 'cdac', 'Memory cell capacitor', 'MIM', ['MIM', 'MOM'], 'U', '27 Nov: MIM for its density'),
  choice('momCase', 'cdac', 'MOM matching case', 'foundry worst case', ['foundry baseline', 'foundry worst case'], 'U', '2 Dec: the MOM model is not silicon-based; the foundry advises the MIM coefficient per area as baseline (0.05 µm) and three times that as worst case (0.15 µm). 7 Dec: design with the worst case', 'fm4m1: A C 0.034 (baseline) and 0.101 (worst case) per √fF'),
  fixed(num('momDensity', 'cdac', 'MOM density relative to MIM', 0.4543, '×', 1, '1', [0.05, 1, 0.0001], 'S', 'fm4m1 measured in layout (7 Dec): 16.9 fF on a finger area of 3.08 × 6.04 µm = 18.60 µm², so 0.909 fF/µm² against 2 fF/µm²', 'open: does the foundry W L mean the finger area or the outer box (45.4 µm²)?')),
  fixed(num('density', 'cdac', 'Capacitor density', 2, 'fF/µm²', 1e-3, 'F/m²', [0.5, 10, 0.1], 'S', 'PDK MIM, confirmed 9 Dec', 'the pair mismatch follows the area of a capacitor')),
  num('cuMin', 'cdac', 'PDK minimum capacitor', 16.9, 'fF', 1e-15, 'F', [5, 100, 0.1], 'S', 'PDK MOM fm4m1, minimum size, 6 fingers (the CDAC unit since 8 Dec); was 35 fF, mim5_2'),
  num('routing', 'cdac', 'Area factor for routing and switches', 1.5, '×', 1, '1', [1, 3, 0.1], 'A', 'review slide 26'),
  num('lsbPerUnit', 'cdac', 'LSB per unit capacitor n u', 4, 'LSB', 1, 'LSB', [1, 32, 1], 'A', 'proposed 8 Dec, to confirm: one unit mismatch must fit the 1 LSB halving tail; was 8 (29 Oct); Chen 2018 has 8 (p. 3056)'),
  num('topUnits', 'cdac', 'First step', 32, 'units', 1, '1', [8, 256, 1], 'A', '29 Oct example array'),
  num('radix', 'cdac', 'Radix of the upper steps', 1.9, '', 1, '1', [1.5, 2, 0.01], 'A', 'sub-radix-2 is decided (U); the value is not'),
  num('halvings', 'cdac', 'Steps below one unit', 3, '', 1, '1', [0, 5, 1], 'A', '29 Oct example array; Chen 2018 has 3 (p. 3056)'),
  choice('slotCal', 'cdac', 'Gain of each read slot', 'not calibrated', ['calibrated', 'not calibrated'], 'A', 'open decision; not calibrated counts the memory gain tones as in MATLAB steps 2b and 4', 'each read slot uses another set of memory cells (Rabuske 2017, eq. 4.42)'),
  num('nTau', 'cdac', 'Settling per step n tau (eps = e^-n tau)', 7.6, 'tau', 1, '1', [1.5, 8, 0.1], 'U', '3 and 7 Dec: simple model, every step settles ln(2^11) = 7.6 tau, one wait for all; was 3.7 tau (23 Nov)'),
  num('minWait', 'cdac', 'Shortest wait of any step', 1, 'tau', 1, '1', [0, 4, 0.1], 'A', 'MATLAB step 7b2: switch drivers and logic need some time per step'),
  num('lastSettle', 'cdac', 'Settling error allowed at the last decisions', 0.1, 'LSB', 1, 'LSB', [0.01, 0.5, 0.01], 'A', 'MATLAB step 7b2: the last decisions have no tolerance, so it goes to the output'),
  num('gainMargin', 'cdac', 'Gain margin of the reach beyond full scale', 2, '%', 0.01, '1', [0, 10, 0.5], 'A', 'MATLAB step 7b: parasitics (step 7g), C TH against C DAC (Rabuske 4.4.2), V REF accuracy'),
  num('decMargin', 'cdac', 'Margin every decision keeps free', 0.2, 'LSB', 1, 'LSB', [0, 1, 0.05], 'A', 'MATLAB step 7b: for one tau per step, offset drift, corners'),
  choice('calMethod', 'cdac', 'Weights in the LUT from', 'measured externally (ideal)', ['measured externally (ideal)', 'on-chip least squares, ramp', 'on-chip LMS'], 'A', 'not decided'),
  choice('halvingOn', 'cdac', 'Steps below one unit made by', 'charge halving', ['charge halving', 'small capacitors'], 'A', 'Multi-step LSB precharge: Craninckx 2007, in Rabuske 2017 p. 41; Chen 2018 p. 3056, after Malki 2014'),

  num('vos', 'comparator', 'Offset before calibration (example; Monte Carlo sigma from Cadence)', 1, 'mV', 1e-3, 'V', [0, 10, 0.1], 'A', 'example'),
  num('vosCal', 'comparator', 'Offset left after calibration', 0.15, 'mV', 1e-3, 'V', [0, 2, 0.01], 'S', 'Malki 2014, p. 1174: calibrated to within 0.15 mV', 'Chen 2018 (p. 3058) calibrates in the background but gives no value'),
  choice('offsetSlot', 'comparator', 'Offset comparison', 'every conversion', ['every conversion', 'during transmit only'], 'U', '23 Nov: background calibration as Chen 2018, one extra comparison per conversion (p. 118)', 'the ADC is idle during transmit; the offset loop can run there back to back'),
  num('compNoise', 'comparator', 'Comparator input noise', 0.1, 'mV rms', 1e-3, 'V', [0, 0.5, 0.005], 'A', 'estimate; Chen 2018 gives no value; Malki 2014 (p. 1181, 40 nm) simulates 0.11 mV for the low-noise comparator'),

  num('tComp', 'comparator', 'Comparator delay at 1 LSB input (Cadence)', null, 'ns', 1e-9, 's', [0.05, 3, 0.01], 'A', 'not measured yet: delay testbench'),
  num('tauReg', 'comparator', 'Regeneration time constant tau reg (Cadence)', null, 'ps', 1e-12, 's', [1, 500, 1], 'A', 'not measured yet: slope of delay against ln(input)'),
  num('kick', 'comparator', 'Kickback charge onto a node (Cadence)', null, 'fC', 1e-15, 'C', [0, 50, 0.01], 'A', 'not measured yet'),
  num('vinCm', 'comparator', 'Input common mode of the comparator', null, 'V', 1, 'V', [0, 1.8, 0.01], 'A', 'set by the memory cells and the summing node; not known yet'),
  num('calRange', 'comparator', 'Offset calibration range (Chen style)', null, 'mV', 1e-3, 'V', [0, 50, 0.1], 'A', 'decided 23 Nov: background calibration as Chen 2018; range not designed yet'),
  num('ron', 'timing', 'Switch on-resistance', null, 'Ω', 1, 'Ω', [50, 4000, 10], 'A', 'not set: needs the switch of the PDK. The Timing page sweeps it', 'with one switch pair per unit capacitor this is the resistance of one unit switch'),
  choice('swSize', 'timing', 'CDAC switches', 'same for every capacitor', ['same for every capacitor', 'one pair per unit capacitor'], 'A', 'not decided; placeholder'),
  num('tSample', 'timing', 'Sampling (read and share) time', 5, 'ns', 1e-9, 's', [0.5, 15, 0.1], 'A', 'illustrative'),
  num('tauDac', 'timing', 'DAC settling time constant', 0.1, 'ns', 1e-9, 's', [0.01, 1, 0.01], 'A', 'illustrative'),
  num('ibias', 'timing', 'Comparator bias current', 50, 'µA', 1e-6, 'A', [5, 500, 5], 'A', 'illustrative'),
  num('gmId', 'timing', 'Comparator gm / ID', 15, '1/V', 1, '1/V', [5, 25, 0.5], 'A', 'illustrative'),
  num('cload', 'timing', 'Comparator load capacitance', 30, 'fF', 1e-15, 'F', [5, 200, 1], 'A', 'illustrative'),
  num('vfinal', 'timing', 'Comparator swing for a valid output', 0.9, 'V', 1, 'V', [0.3, 1.8, 0.05], 'A', 'illustrative'),
  num('tLogic', 'timing', 'Logic delay per decision', 0.2, 'ns', 1e-9, 's', [0, 1, 0.01], 'A', 'illustrative'),
  num('t1Dec', 'timing', 'Number 1: comparator decides (clock rise to decision)', 431, 'ps', 1e-12, 's', [20, 3000, 0.1], 'S', 'Li 2024 Table 3.2 p. 31, post-layout, input 1/10 sigma (schematic 367 ps); was Wang 366 ps'),
  num('t2Down', 'timing', 'Number 2: decision to clock low (clock gates)', 322.1, 'ps', 1e-12, 's', [20, 3000, 0.1], 'S', 'own Cadence, standard cells, tt (3 Dec); ss 85 °C 455.2 ps; was Wang 736 ps'),
  num('t3Reset', 'timing', 'Number 3: comparator reset', 137, 'ps', 1e-12, 's', [20, 3000, 0.1], 'S', 'Li 2024 Table 3.3 p. 32, post-layout (schematic 80.5 ps); was Wang 263 ps'),
  num('t4Up', 'timing', 'Number 4: reset to clock high (clock gates)', 330.9, 'ps', 1e-12, 's', [20, 3000, 0.1], 'S', 'own Cadence, standard cells, tt (3 Dec); ss 85 °C 481.4 ps; was Wang 783 ps'),
  num('t5Blue', 'timing', 'Number 5: decision to CDAC switch (DFF and driver)', 520.2, 'ps', 1e-12, 's', [20, 3000, 0.1], 'S', 'own Cadence, tt (3 Dec): bus X4, gate, DFF, driver INV X2 + X8, 50 fF load (A); ss 85 °C 747.4 ps; was Wang 511 ps'),
  num('tOver', 'timing', 'Read, node short and CDAC reset per conversion', 0.62, 'ns', 1e-9, 's', [0, 5, 0.01], 'A', 'typical value; times the slow factor it gives read 0.5 ns + node short 0.39 ns at ss (MATLAB, 7 Dec); was 0.57 ns (1 Dec)'),
  num('kSlow', 'timing', 'Slow corner factor on all delays', 1.44, '×', 1, '1', [1, 3, 0.01], 'D', 'own Cadence, standard cells at ss 85 °C against tt (3 Dec); used for the comparator too (A)'),
  num('ronW', 'timing', 'R on × W of one CDAC switch (Cadence)', null, 'Ω·µm', 1e-6, 'Ω·m', [100, 20000, 10], 'A', 'not measured yet: one switch at the node common mode, V DS near 0'),
  num('jitter', 'timing', 'Sampling clock jitter', 1, 'ps rms', 1e-12, 's', [0, 20, 0.1], 'A', 'illustrative'),

  num('tChg', 'reference', 'Reservoir refill time T CHG', 12.5, 'ns', 1e-9, 's', [2.5, 25, 0.5], 'S', 'Guo 2024, p. 2607 and Fig. 4(b): the reservoir is recharged for a fixed T CHG = 12.5 ns while the conversion runs', 'Zaan uses the Guo 2024 reservoir; jitter on this time is listed in the noise budget, not set'),
  num('tIntShare', 'reference', 'T int share of the clock period', 0.75, '', 1, '1', [0.25, 0.95, 0.05], 'S', 'Chen 2018, p. 3056: T int = 25 ns = 3/4 of the period', 'the CDAC precharge current flows for T int = share / fs'),
  num('rsvRatio', 'reference', 'Reservoir to CDAC capacitance ratio C RSV / C DAC', 1, '', 1, '1', [0.25, 10, 0.05], 'S', 'Guo 2024, p. 2610: the reservoir has a similar capacitance as the CDAC'),
  num('vdd', 'reference', 'Supply voltage V DD', 1.8, 'V', 1, 'V', [1, 5, 0.1], 'A', 'placeholder', 'Chen 2018 uses 1.8 V (p. 3059)'),

  num('chipW', 'chip', 'Chip width', 3.2, 'mm', 1e-3, 'm', [1, 10, 0.1], 'A', 'placeholder'),
  num('chipH', 'chip', 'Chip height', 5, 'mm', 1e-3, 'm', [1, 10, 0.1], 'A', 'placeholder'),

  num('iqTaps', 'iq', 'Low-pass filter taps', 63, '', 1, '1', [7, 127, 2], 'A', 'illustrative'),
  num('iqDecim', 'iq', 'Decimation factor', 4, '', 1, '1', [1, 8, 1], 'A', 'illustrative'),
  num('iqCut', 'iq', 'Low-pass cutoff (empty = half the echo band)', null, 'MHz', 1e6, 'Hz', [0.5, 10, 0.1], 'A', 'not decided'),
  num('iqTest', 'iq', 'Test tone (empty = inside the band)', null, 'MHz', 1e6, 'Hz', [1, 19, 0.01], 'A', 'not decided'),

  num('chips', 'sim', 'Monte Carlo chips', 100, '', 1, '1', [10, 400, 10], 'A', 'simulation setting'),
  num('seed', 'sim', 'Random seed', 1, '', 1, '1', [1, 999, 1], 'A', 'simulation setting'),
];

export function createValues() {
  return SEED.map((v) => ({ ...v }));
}

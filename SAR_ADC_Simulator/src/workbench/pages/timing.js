// Timing budget page: how one period is spent and what is left for the comparator and the logic.
// No comparator or logic delay is assumed. The switch resistance is not set, so it is swept.

import { card, fill, widthOf, plot, explain, eng, num, esc, COL } from '../kit.js';
import { timingCase, timingCases, stepCaps, stepSettling, settlingPerOhm, asyncCycle, PRIOR, cycleOf, MARGINAL } from '../../zaan/model/timingBudget.js';
import { timeTable, builderConstants, stepWaits } from '../../zaan/model/weightBuilder.js';
import { changed } from '../store.js';

// ngspice run of the settling (spice/settling.mjs); loaded like the data of the Conversion page
let spice = null;
let last = null;
const loaded = (async () => {
  try {
    spice = await (await fetch('src/workbench/data/spice-settling.json')).json();
  } catch {
    spice = null;
  }
  if (last && document.getElementById('tbSteps')) drawSteps(last);
})();

const SWEEP = [0, 250, 500, 1000, 2000];
const WORD = { fits: 'fits with margin', marginal: 'marginal', 'not shown': 'does not fit as shown so far' };
const CLS = { fits: 'ok', marginal: 'warn', 'not shown': 'bad' };
const GUO = cycleOf(PRIOR.guo);
const CHEN = cycleOf(PRIOR.chen);

/** The case the summary bar and the lead show: the present weights, the reservoir (Guo, decided 18 Nov) and Chen's offset comparison (decided 23 Nov). */
export function mainCase(ctx) {
  return timingCase(ctx.d, ctx.P, { ron: ctx.P.ron || 0, scheme: 'reservoir', extraHalf: false, offsetCmp: true, mode: ctx.P.swMode, allow: allowOf(ctx) });
}

/** What mismatch and offset leave of tolerance + ½ LSB at every decision: the error the settling may have (budget.js). */
function allowOf(ctx) {
  return ctx.tolNeed.map((r) => r.allow);
}

/** The asynchronous bit cycle with numbers 1 to 5 from the side panel, at typical (k = 1) or at the slow corner (k = slow factor). */
export function bitCycle(ctx, slow = false) {
  const P = ctx.P;
  return asyncCycle({ t1: P.t1Dec, t2: P.t2Down, t3: P.t3Reset, t4: P.t4Up, t5: P.t5Blue, over: P.tOver, period: 1 / P.fs, k: slow ? P.kSlow : 1, offsetCmp: P.offsetCmp });
}

const caseName = (k) => `${k.decisions} decisions${k.offsetCmp ? ' + offset comparison' : ''}`;
const refName = (k) => (k.scheme === 'pingpong' ? 'two CDACs' : 'reservoir');
const ns = (t) => `${num(t * 1e9, 2)} ns`;
const table = (head, rows) => `<div class="tablewrap"><table class="tbl"><thead><tr>${head.map((h) => `<th>${h}</th>`).join('')}</tr></thead><tbody>${rows.map((r) => `<tr>${r.map((x) => `<td>${x}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;

const ps = (x) => num(x * 1e12, 0);

export const page = {
  id: 'timing',
  title: 'Bit cycle and decisions',
  main() {
    return `${card('tmCycle', '1. One bit cycle: what happens, in order', '', 'wide')}
      ${card('tmFit', '2. How many decisions fit in one period', '', 'wide')}
      ${card('tmSettle', '3. How the CDAC settles inside the cycle', '', 'wide')}
      ${card('tmRed', '4. What redundancy buys here: a smaller switch, at the cost of cycles', '', 'wide')}
      ${card('tmSwitch', '5. The CDAC switch: how strong it must be', '', 'wide')}
      ${card('tmPrior', '6. What the prior art did', '', 'wide')}
      ${card('tbWaits', 'MATLAB 7b2: the wait each step of these weights needs', '', 'wide')}
      ${card('tbTable', 'MATLAB 7b: weights for every settling target (settling counted in series, the older view)', '', 'wide')}
      ${explain('How to read this page', [
        'Read the cards in order: one bit cycle (1), how many fit (2), how the CDAC settles inside it (3), what redundancy changes (4), the switch it needs (5). Every number follows from numbers 1 to 5 in the side panel.',
        'Numbers 1 and 3 (comparator) start at Li 2024 post-layout (Tables 3.2 and 3.3, pp. 31 to 32), the comparator of Chen 2018; numbers 2, 4 and 5 are your own Cadence runs with standard cells at typical (3 Dec). The slow factor 1.44 is your ss 85 °C against tt. Earlier defaults: Wang 2026 post-layout (Tables 3.3 and 3.4).',
        'Not known yet: the comparator (numbers 1 and 3 are still the numbers of Wang), the switch resistance per width (R on × W, one switch at the node common mode), and the common mode of the summing nodes.',
      ])}`;
  },
  update(store, ctx) {
    drawCycle(ctx);
    drawFit(ctx);
    drawSettle(ctx);
    drawRed(ctx);
    drawSwitchNow(ctx);
    drawPrior();
    drawTable(store, ctx);
  },
};

/** Card 1: the timeline of one bit, drawn from numbers 1 to 5. */
function drawCycle(ctx) {
  const P = ctx.P;
  const [t1, t2, t3, t4, t5] = [P.t1Dec, P.t2Down, P.t3Reset, P.t4Up, P.t5Blue];
  const dec = t1, fall = t1 + t2, rst = fall + t3, rise = rst + t4, sw = t1 + t5, win = rise - sw;
  const W = 1000, x0 = 140, span = rise * 1.1;
  const sx = (t) => x0 + (t / span) * (W - x0 - 10);
  const bar = (y, a, b, fc, txt, dark = false) => (b > a ? `<rect x="${sx(a)}" y="${y - 13}" width="${Math.max(1, sx(b) - sx(a))}" height="26" rx="3" style="fill:${fc}"/>${txt ? `<text x="${(sx(a) + sx(b)) / 2}" y="${y + 4}" text-anchor="middle" style="fill:${dark ? 'var(--ink)' : '#fff'};font-size:12px">${esc(txt)}</text>` : ''}` : '');
  const arrow = (y, a, b, col, txt) => `<line x1="${sx(a)}" x2="${sx(b)}" y1="${y}" y2="${y}" style="stroke:${col};stroke-width:1.5" marker-start="url(#tmA)" marker-end="url(#tmA)"/>${txt ? `<text x="${(sx(a) + sx(b)) / 2}" y="${y - 5}" text-anchor="middle" style="fill:${col};font-size:12px">${esc(txt)}</text>` : ''}`;
  const vline = (t, txt) => { const end = sx(t) > W - 200; return `<line x1="${sx(t)}" x2="${sx(t)}" y1="16" y2="232" style="stroke:var(--muted);stroke-dasharray:3 3"/><text x="${end ? sx(t) - 4 : sx(t) + 4}" y="12" text-anchor="${end ? 'end' : 'start'}" style="fill:var(--muted);font-size:11.5px">${esc(txt)}</text>`; };
  let g = '<defs><marker id="tmA" viewBox="0 0 8 8" refX="4" refY="4" markerWidth="6" markerHeight="6" orient="auto-start-reverse"><path d="M0,0 L8,4 L0,8 z" style="fill:var(--muted)"/></marker></defs>';
  g += [['Comparator clock', 40], ['Comparator', 100], ['Logic path', 155], ['Summing nodes', 205]].map(([n, y]) => `<text x="6" y="${y + 4}" class="lbl">${n}</text>`).join('');
  g += vline(dec, 'decision') + vline(sw, 'switch closes') + vline(rise, 'next decision starts');
  g += bar(40, 0, fall, 'var(--clk)', 'high: compare') + bar(40, fall, rise, 'color-mix(in srgb, var(--clk) 28%, var(--panel2))', 'low: reset', true) + bar(40, rise, span, 'var(--clk)', '');
  g += arrow(70, dec, fall, 'var(--clk)', `2 gates ${ps(t2)} ps`) + arrow(70, rst, rise, 'var(--clk)', `4 gates ${ps(t4)} ps`);
  g += bar(100, 0, dec, 'var(--an)', `1 decide ${ps(t1)}`) + bar(100, dec, fall, 'var(--panel2)', 'holds the decision', true) + bar(100, fall, rst, 'var(--an)', `3 reset ${ps(t3)}`) + bar(100, rst, rise, 'var(--panel2)', 'ready', true);
  g += bar(155, dec, sw, 'var(--dig)', `5 DFF and driver ${ps(t5)}`) + bar(155, sw, span, 'color-mix(in srgb, var(--dig) 28%, var(--panel2))', 'switch closed', true);
  const pts = [];
  for (let i = 0; i <= 40; i++) pts.push(`${sx(sw + ((rise - sw) * i) / 40)},${205 - 16 * Math.exp(-i / 7)}`);
  g += `<path d="M${sx(0)},205 L${sx(sw)},205 M${pts.join(' L')} L${sx(span)},205" style="fill:none;stroke:var(--ref);stroke-width:2.2"/>`;
  g += arrow(226, sw, rise, 'var(--ref)', '') + `<text x="${(sx(sw) + sx(rise)) / 2}" y="246" text-anchor="middle" style="fill:var(--ref);font-weight:600;font-size:12.5px">6 settling window ${ps(win)} ps</text>`;
  const steps = `<ol class="whyl">
    <li><b>1 Decide</b> (${ps(t1)} ps): the clock rises; the comparator compares the two summing nodes and one of its outputs flips.</li>
    <li><b>2 Clock gates down</b> (${ps(t2)} ps): the AND2 sees "decided"; NAND3, buffer and inverter pull the clock low.</li>
    <li><b>3 Reset</b> (${ps(t3)} ps): with the clock low the comparator resets; both outputs return.</li>
    <li><b>4 Clock gates up</b> (${ps(t4)} ps): the AND2 sees "ready"; the same gates raise the clock and the next decision starts.</li>
    <li><b>5 Logic path</b> (${ps(t5)} ps, at the same time as 2): the decision clocks the DFF of this bit; its driver closes the CDAC switch with the sign of the bit.</li>
    <li><b>6 Settling window</b> (2 + 3 + 4 − 5 = ${ps(win)} ps): the charge of that CDAC step flows onto the nodes and must arrive before the next decision.</li></ol>`;
  fill('tmCycle', `<svg viewBox="0 0 ${W} 252" class="tsvg" role="img" aria-label="One bit cycle">${g}</svg>${steps}`,
    `Bit cycle = 1 + 2 + 3 + 4 = ${ps(rise)} ps at typical. The comparator clocks itself (Chen 2018 thesis p. 115 to 117, Wang 2026 p. 29 to 32): no fast clock, and every bit takes only as long as it needs.`);
}

/** Card 2: decisions against the period. */
function drawFit(ctx) {
  const { P, d } = ctx;
  const T = 1 / P.fs;
  const t = bitCycle(ctx), s = bitCycle(ctx, true);
  const v = (x) => `${eng(x, 's')} ${x <= T + 1e-15 ? '<span class="tbv ok"><b>fits</b></span>' : '<span class="tbv bad"><b>too long</b></span>'}`;
  const rows = [10, 11, 12, 13, 14].map((n) => [`${n} decisions + offset${n === d.decisions ? ' (these weights)' : ''}`, eng((T - P.tOver) / (n + 1), 's'), v(t.conversion(n)), v(s.conversion(n))]);
  fill('tmFit', `${table(['', 'Bit cycle allowed', `Conversion at typical (cycle ${eng(t.cycle, 's')})`, `At slow × ${num(P.kSlow, 2)} (cycle ${eng(s.cycle, 's')})`], rows)}<p><b>Decisions that fit: ${t.decisions} at typical, ${s.decisions} at slow.</b></p>`,
    `Every extra decision is one more whole bit cycle. With N decisions the cycle may be at most (${eng(T, 's')} − read, short and reset ${eng(P.tOver, 's')}) / (N + 1); one cycle goes to the offset comparison (Chen p. 118, decided 23 Nov). So more redundancy asks for a faster comparator (1, 3) or faster clock gates (2, 4).`);
}

/** Card 3: charge sharing of step 1, worked out. */
function drawSettle(ctx) {
  const { P, d } = ctx;
  const caps = stepCaps(d);
  const s1 = caps[0];
  const cu = Math.min(...caps.map((x) => x.c));
  const ws = stepWaits(d.weights, { vos: P.vosCal, dMargin: P.decMargin, lastErr: P.lastSettle, minWait: P.minWait }, builderConstants(P, d));
  const R = P.ron ? (2 * P.ron * cu) / s1.c : 100; // two switches of R on C u / C 1, one pair per unit capacitor; or 100 ohm (A)
  const tau = (R * s1.c * s1.cd) / (s1.c + s1.cd);
  const room = ws[0] && ws[0].room > 0 ? ws[0].room : null;
  const win = bitCycle(ctx).window;
  const tx = (n) => (n === null ? 'no room' : `${num(n, 2)} τ = ${eng(n * tau, 's')} ${n * tau <= win ? '(fits the window)' : '(longer than the window)'}`);
  fill('tmSettle', `<p>Two capacitors at <b>different voltages</b> are joined through the switch, and charge flows until their voltages are equal. The summing node is not empty, and that is fine: what it already holds decides <b>where</b> the voltage ends, not <b>how fast</b> it gets there. The difference dies out as e<sup>−t/τ</sup> with τ = R × C 0 C j / (C 0 + C j): the two capacitors in series through the switch path. The charge still on its way is w j × e<sup>−t/τ</sup> LSB, and the next decision needs it below ½ LSB (binary) or below the room the redundancy leaves.</p>`
    + table(['Step 1 of these weights', 'Value', 'Where it comes from'], [
      ['Weight w 1', `${num(s1.w, 1)} LSB`, 'the weights in use'],
      ['C 1 (the step) and C 0 (on the nodes)', `${eng(s1.c, 'F')} and ${eng(s1.cd, 'F')}`, 'charge model, half circuit'],
      ['Switch path R', eng(R, 'Ω'), P.ron ? 'two switches of R on × C u / C 1 (one pair per unit capacitor)' : 'R on not set: 100 Ω assumed (A); set it in the side panel'],
      ['τ = R × C 1 C 0 / (C 1 + C 0)', eng(tau, 's'), 'Ω × F = s'],
      ['Binary: down to ½ LSB, n = ln(w 1 / 0.5)', tx(Math.log(s1.w / 0.5)), ''],
      [`Redundant: down to the room${room ? ` of ${num(room, 2)} LSB` : ''}, n = ln(w 1 / room)`, tx(room ? Math.log(s1.w / room) : null), 'room = tolerance − mismatch − offset − margin (MATLAB 7b2)'],
      ['Settling window (card 1)', eng(win, 's'), '2 + 3 + 4 − 5'],
    ]),
    'Redundancy does not make the charge move faster: it lets the next decision start while a known part is still on its way, because a later step can repair it.');
}

/** Card 4: binary, the weights in use and one decision more. */
function drawRed(ctx) {
  const { P, d } = ctx;
  const T = 1 / P.fs;
  const t = bitCycle(ctx), s = bitCycle(ctx, true);
  const caps = stepCaps(d);
  const cL = caps[0].c / caps[0].w;
  const capsOf = (w) => { let on = caps[0].cd; return w.map((wj) => { const x = { w: wj, c: wj * cL, cd: on }; on += wj * cL; return x; }); };
  const worst = (w) => Math.max(...settlingPerOhm(capsOf(w), 'unit').map((x) => x.kRed));
  const tt = timeTable({ vos: P.vosCal, gMargin: P.gainMargin, dMargin: P.decMargin }, builderConstants(P, d));
  const more = tt.rows.filter((r) => r.w && r.decisions === d.decisions + 1).sort((a, b) => a.nTau - b.nTau)[0];
  const lists = [['Binary', [256, 128, 64, 32, 16, 8, 4, 2, 1]], ['These weights', d.weights], ...(more ? [[`One decision more (MATLAB 7b, ${num(more.nTau, 1)} τ)`, more.w]] : [])];
  const cuD = Math.min(...caps.map((x) => x.c)); // the unit capacitor of the design: resistances are given per unit switch of that size
  const rOf = (w) => (t.window / worst(w)) * ((Math.min(...w) * cL) / cuD);
  const rBin = rOf(lists[0][1]);
  const cols = lists.map(([name, w]) => { const n = w.length + 1; const r = rOf(w); return { name, n, tT: t.conversion(n), tS: s.conversion(n), r, rel: rBin / r }; });
  const f = (x) => `${eng(x, 's')} ${x <= T + 1e-15 ? '<span class="tbv ok"><b>fits</b></span>' : '<span class="tbv bad"><b>too long</b></span>'}`;
  fill('tmRed', table(['', ...cols.map((c) => esc(c.name))], [
    ['Decisions', ...cols.map((c) => `${c.n}`)],
    ['Conversion at typical', ...cols.map((c) => f(c.tT))],
    ['Conversion at slow', ...cols.map((c) => f(c.tS))],
    [`Largest R on per unit switch (${eng(cuD, 'F')} unit) for the window, typical`, ...cols.map((c) => eng(c.r, 'Ω'))],
    ['Switch width against binary', ...cols.map((c) => `${num(c.rel, 2)} ×`)],
  ]), 'Cause and effect: redundancy lowers the settling each step needs, so the switch may be weaker: narrower, less channel charge, a smaller driver. It does not shorten the conversion here, because the settling already hides in the window; every extra decision costs a whole bit cycle. Redundancy is needed anyway for matching with the foundry coefficients (Matching page; binary fails there). Settling here uses the tolerance alone (optimistic); with mismatch and offset, see card 5.');
}

/** Card 5: the unit switch the window allows, and its width once R on × W is measured. */
function drawSwitchNow(ctx) {
  const { P, d } = ctx;
  const caps = stepCaps(d);
  const st = settlingPerOhm(caps, 'unit', allowOf(ctx));
  const red = Math.max(...st.map((x) => x.kRed)), bin = Math.max(...st.map((x) => x.kBin));
  const t = bitCycle(ctx), s = bitCycle(ctx, true);
  const units1 = caps[0].c / Math.min(...caps.map((x) => x.c));
  const rT = t.window / red;
  const w = P.ronW ? P.ronW / rT : null;
  fill('tmSwitch', table(['', 'Typical', `Slow × ${num(P.kSlow, 2)}`, 'How'], [
    ['Largest R on of one unit switch, with mismatch and offset', eng(rT, 'Ω'), eng(s.window / red, 'Ω'), 'window / worst step of the settling network; allowed error from the budget'],
    ['The same, settling to ½ LSB as binary would', eng(t.window / bin, 'Ω'), eng(s.window / bin, 'Ω'), 'what the redundancy saves'],
    ['R on × W of your switch', P.ronW ? `${num(P.ronW * 1e6, 0)} Ω·µm` : '<span class="dim">not measured yet</span>', '', 'one switch at the node common mode in Cadence, V DS near 0; keep it local'],
    ['Width of one unit switch', w ? `${num(w * 1e6, 2)} µm` : '–', '', 'R on × W / R on'],
    [`Width of the step-1 switch (${num(units1, 0)} units)`, w ? `${num(w * 1e6 * units1, 1)} µm` : '–', '', 'scaled with its capacitor, so every step settles alike'],
  ]), 'Cause and effect: a wider switch settles faster, but holds more channel charge (injection) and is a bigger load for its driver, so number 5 grows and the window shrinks. At the slow corner the switch is slower too: compare with R on at that corner.');
}

/** Card 6: prior art, printed pages. */
function drawPrior() {
  fill('tmPrior', table(['', 'Chen 2018', 'Wang 2026 (loop of Li 2024)', 'Guo 2024', 'Zaan'], [
    ['Period', '33.3 ns, 30 MHz (thesis p. 104)', '40 ns, 25 MHz clock (p. 28, 48)', '25 ns (p. 2607)', '25 ns, 40 MS/s'],
    ['Cycles per conversion', '10 bits + 1 offset comparison (p. 115 to 116, 118)', '9 or 10 bits (p. 30)', '11: 10 bits + 1 redundant (p. 2607)', 'decisions + 1 offset comparison'],
    ['Loop', 'self-timed: DFF pairs clocked by the comparator outputs (p. 115 to 117)', 'the same; full bit cycle 1.69 / 2.15 ns schematic / post-layout (D from Table 3.3, p. 31)', 'not checked', 'the same loop (card 1)'],
    ['Reference', 'two CDACs take turns, current-source precharge (p. 113)', 'two CDACs, current-source precharge (p. 27 to 29)', 'one CDAC, reservoir shared during the MSB (p. 2607, 2610)', 'one CDAC, reservoir (decided 18 Nov)'],
    ['Redundancy', 'none (binary)', 'none (binary)', 'one decision', 'needed for matching (2 Dec)'],
  ]), 'In Chen and Wang the clock path sets the pace and the settling fits inside it: "the SAR logic path should be faster than the asynchronous clock-control path to leave enough settling time for CDAC switching" (Wang p. 29). Guo values are repository notes, not checked again.');
}

function drawSteps(ctx) {
  const { d, P } = ctx;
  const mode = P.swMode;
  const st = stepSettling(stepCaps(d), 1000, mode, allowOf(ctx));
  const sp = spice ? spice.runs.find((r) => r.mode === mode) : null;
  const same = spice && JSON.stringify(spice.weights) === JSON.stringify(d.weights);
  fill('tbSteps', table(['Step', 'Weight [LSB]', 'Capacitor', 'On the nodes before', 'Own time constant per kΩ', 'Tolerance and allowed error at the next decision [LSB]', 'Settling per kΩ, redundant', 'Settling per kΩ, to ½ LSB', 'ngspice / model'],
    st.map((s, j) => [`${j + 1}`, num(s.w, s.w < 1 ? 1 : 0), eng(s.c, 'F'), eng(s.cd, 'F'), ns(s.tau), `${num(s.tolNext, 1)} / ${num(s.level, 2)}`, `<b>${ns(s.tRed)}</b>`, ns(s.tBin), same && sp ? num(sp.steps[j].tSpice / sp.steps[j].tModel, 2) : 'other weights'])),
    `Own time constant: τ = 2 R C j C d / (C j + C d), the new capacitor with what is on the nodes. ${mode === 'same' ? 'With the same switch everywhere a small step settles much slower than its own time constant: the node first moves too far and then comes back with the time constant of the largest capacitor, which is still connected behind its own switches.' : 'With a switch pair per unit capacitor every branch has the same R C, so no slow tail remains.'} Sum, redundant: ${ns(st.reduce((a, s) => a + s.tRed, 0))} per kΩ; to ½ LSB: ${ns(st.reduce((a, s) => a + s.tBin, 0))} per kΩ. Each step settles to the allowed error of the next decision: its tolerance + ½ LSB minus what mismatch (3σ) and offset already use, the same rule as the redundancy check. Worst case residue, earlier steps taken as settled (optimistic), memory cells as one capacitor. ${sp ? `ngspice ${esc(spice.ngspice)} with ideal switches of ${num(sp.ron, 0)} Ω, time to e⁻³ of the start (spice/settling.mjs, ${esc(spice.generated)}).` : 'ngspice data not loaded.'}`);
}

/** The 7b time table: for every n tau the cheapest weight list, its decisions and T / tau; with the Cadence numbers also in ns. */
function drawTable(store, ctx) {
  const { P, d } = ctx;
  const K = builderConstants(P, d);
  const tt = timeTable({ vos: P.vosCal, gMargin: P.gainMargin, dMargin: P.decMargin }, K);
  const tauU = P.ron ? 2 * P.ron * P.cu : null; // a unit step settles through two switches, one per plate (A)
  const tc = P.tComp != null ? P.tComp + (P.tLogic || 0) : null;
  const rNow = tauU && tc != null ? tc / tauU : null;
  const wOpts = { vos: P.vosCal, dMargin: P.decMargin, lastErr: P.lastSettle, minWait: P.minWait };
  const per = tt.rows.map((row) => {
    if (!row.w) return null;
    const ws = stepWaits(row.w, wOpts, K);
    if (ws.some((x) => x.n === null)) return null;
    const sum = ws.reduce((a, x) => a + x.n, 0);
    return { sum, T: tt.rList.map((r) => row.decisions * r + sum) };
  });
  const bestPer = tt.rList.map((_, j) => { let bi = -1; per.forEach((p, i) => { if (p && (bi < 0 || p.T[j] < per[bi].T[j])) bi = i; }); return bi; });
  const head = ['n τ (one wait)', 'left', 'decisions', 'settling: one wait / a wait per step', ...tt.rList.map((r) => `T / τ at r = ${r}: one wait / per step`), ...(rNow ? [`T with your numbers (r = ${num(rNow, 1)}), per step`] : []), 'weights [LSB]', ''];
  const body = tt.rows.map((row, i) => {
    if (!row.w) return `<tr><td class="num">${num(row.nTau, 1)}</td><td class="num">${num(Math.exp(-row.nTau) * 100, 1)} %</td><td colspan="${head.length - 2}" class="dim">no list: the bottom steps cannot hold the unsettled part</td></tr>`;
    const p = per[i];
    const tCells = row.T.map((t, j) => `<td class="num">${num(t, 1)} / ${p ? `<b>${num(p.T[j], 1)}</b>${bestPer[j] === i ? ' *' : ''}` : '–'}</td>`).join('');
    const mine = rNow ? `<td class="num">${p ? eng(row.decisions * tc + p.sum * tauU, 's') : '–'}</td>` : '';
    const now = Math.abs(row.nTau - P.nTau) < 1e-9;
    return `<tr${now ? ' class="grp"' : ''}><td class="num">${num(row.nTau, 1)}${now ? ' (set)' : ''}</td><td class="num">${num(Math.exp(-row.nTau) * 100, 1)} %</td><td class="num">${row.decisions}</td><td class="num">${num(row.settle, 1)} τ / ${p ? `<b>${num(p.sum, 1)} τ</b>` : '–'}</td>${tCells}${mine}<td>${row.w.join(' ')}</td><td><button class="btn" data-ttuse="${i}">use</button></td></tr>`;
  }).join('');
  fill('tbTable', `<div class="tablewrap"><table class="tbl"><thead><tr>${head.map((h) => `<th>${h}</th>`).join('')}</tr></thead><tbody>${body}</tbody></table></div>`,
    `Each row: the weights designed backwards from what every decision needs (mismatch, offset ${eng(P.vosCal, 'V')}, settling e^(−n τ), plus ${num(P.decMargin, 2)} LSB margin and ${num(P.gainMargin * 100, 1)} % gain margin), the same builder as MATLAB step 7b, designed for one wait n τ after every step. Bold: the same list with a wait per step instead (MATLAB step 7b2): each step waits only ln(w / room) τ, at least ${num(P.minWait, 1)} τ, the last decisions ${num(P.lastSettle, 2)} LSB. Conversion time in units of τ: T / τ = N dec · r + the waits, with r = (comparator + logic delay) / τ. <b>*</b>: shortest with a wait per step for that r. ${rNow ? `With your switch (${num(P.ron, 0)} Ω, τ = 2 R on C u = ${eng(tauU, 's')}) and comparator plus logic ${eng(tc, 's')}, r = ${num(rNow, 1)}.` : 'Set the switch resistance (side panel) and the comparator delay (Comparator page) to see T in ns.'} "use" puts the list in SAR ADC › Weights and sets n τ.`);
  drawWaits(ctx, K, wOpts, tauU);
  document.querySelectorAll('[data-ttuse]').forEach((b) => {
    b.onclick = () => {
      const row = tt.rows[+b.dataset.ttuse];
      store.ui.weightMode = 'custom';
      store.ui.customWeights = row.w.join(', ');
      const v = store.values.find((x) => x.id === 'nTau');
      if (v) v.value = row.nTau;
      changed('values');
      changed('side');
    };
  });
}

/** Largest unit switch resistance for the settling time per step: R on <= t settle / (2 n tau C u). */
function drawSwitch(ctx) {
  const { P, d } = ctx;
  const k = mainCase(ctx);
  const tDec = (1 / P.fs - (P.tSample || 0)) / k.cycles;
  const tSettle = tDec - (P.tComp ?? 0) - (P.tLogic || 0);
  const rMax = tSettle > 0 ? tSettle / (2 * P.nTau * P.cu) : 0;
  fill('tbSwitch', table(['', 'Value', 'How'], [
    ['Time per cycle', eng(tDec, 's'), `(1 / fs − sampling ${eng(P.tSample || 0, 's')}) / ${k.cycles} cycles (${d.decisions} decisions + Chen's offset comparison)`],
    ['Comparator and logic', P.tComp != null ? `${eng(P.tComp, 's')} + ${eng(P.tLogic || 0, 's')}` : `<span class="dim">comparator not measured yet</span> + ${eng(P.tLogic || 0, 's')} logic`, 'Comparator page; logic delay in the side panel'],
    ['Left for settling', eng(tSettle, 's'), P.tComp != null ? 'per step' : 'upper bound: the comparator delay is still missing'],
    ['Largest R on of one unit switch', rMax > 0 ? eng(rMax, 'Ω') : 'no time left', `t settle / (2 n τ C u) = ${eng(tSettle, 's')} / (2 × ${num(P.nTau, 1)} × ${eng(P.cu, 'F')}); two switches per unit, one per plate (A)`],
    ['Set in the side panel', P.ron ? `${eng(P.ron, 'Ω')} ${P.ron <= rMax ? '(fits)' : '(too large)'}` : '<span class="dim">not set</span>', 'from the gm/ID table at V DS near 0 (R on · W), kept in local-data'],
  ]), 'The unit capacitor with its own switches is the cell every step is built from (one switch pair per unit capacitor), so every step has the same τ = 2 R on C u. The width follows from R on · W of the lookup table at V DS ≈ 0.');
}

/** The wait after every step of the weights in use: what the self-timed delay of each decision must be. */
function drawWaits(ctx, K, wOpts, tauU) {
  const { P, d } = ctx;
  const w = d.weights;
  const ws = stepWaits(w, wOpts, K);
  const sum = ws.reduce((a, x) => a + (x.n ?? 0), 0);
  const rows = w.map((wk, k) => [`${k + 1}`, `${num(wk, 2)} LSB`, `${num(ws[k].room, 2)} LSB${ws[k + 1] === undefined ? '' : ''}`, ws[k].n === null ? '<b class="bad">no room</b>' : `${num(ws[k].n, 2)} τ`, ws[k].n !== null && tauU ? eng(ws[k].n * tauU, 's') : '']);
  fill('tbWaits', table(['Step', 'Weight', 'Room at the next decision', 'Wait', 'Wait with your switch'], rows),
    `The unsettled part of a step, w e^(−n), must fit in the room the next decision has left: room = tolerance − mismatch − offset − margin (the last decisions: ${num(P.lastSettle, 2)} LSB). So n = ln(w / room), at least ${num(P.minWait, 1)} τ. In total ${num(sum, 1)} τ, against ${num(w.length * P.nTau, 1)} τ with ${num(P.nTau, 1)} τ after every step. Every step has the same τ (one unit cell with its own switch); only the wait differs, set by the self-timed delay of each decision. ${tauU ? '' : 'Set the switch resistance in the side panel to see the waits in ns.'}`);
}


// Levers page: which settings close the gaps of the design for the least cost.

import { card, fill, esc, num } from '../kit.js';
import { runLevers } from '../levers.js';

let memo = { key: '', res: null };
const sgn = (x, dg = 2) => `${x > 0 ? '+' : x < 0 ? '−' : '±'}${num(Math.abs(x), dg)}`;
const tag = (txt, cls) => `<span class="tbv ${cls}"><b>${txt}</b></span>`;
const ns = (s) => num(s * 1e9, 1);
const ORDER = { free: 0, small: 1, medium: 2, large: 3 };
const conv = (m) => tag(`${ns(m.convTyp)} / ${ns(m.convSlow)} ns`, m.convSlow <= m.period ? 'ok' : m.convTyp <= m.period ? 'warn' : 'bad');
const enobTag = (m) => (m.aim == null ? num(m.enob, 2) : tag(num(m.enob, 2), m.enob >= m.aim ? 'ok' : 'warn'));
const names = (rs, f) => rs.map((r) => `${esc(r.name.toLowerCase())} (${f(r)})`).join(' and ') || 'none among the cheap levers';

const zero = '<span class="dim">0</span>';
function costCell(r) {
  const out = [];
  if (Math.abs(r.d.area) >= 0.005) out.push(`area ${sgn(r.d.area * 100, 0)} %`);
  if (Math.abs(r.d.power) >= 0.005) out.push(`power ${sgn(r.d.power * 100, 0)} %`);
  if (Math.abs(r.d.energy - 1) > 1e-6) out.push(`comparator energy × ${num(r.d.energy, 2)}`);
  return out.join('<br>') || zero;
}
function line(r) {
  const e = r.d.enob, t = r.d.convTyp * 1e9, ts = r.d.convSlow * 1e9;
  return `<tr><td class="lvn">${esc(r.name)}${r.why ? `<div class="dim">${esc(r.why)}</div>` : ''}${r.m.roomOk ? '' : `<div>${tag('no tolerance left', 'bad')}</div>`}</td>
    <td class="num">${e === null ? '<span class="dim">–</span>' : Math.abs(e) < 0.005 ? zero : tag(sgn(e), e > 0 ? 'ok' : 'bad')}</td>
    <td class="num">${Math.abs(t) >= 0.005 ? tag(`${sgn(t, 1)} ns`, t < 0 ? 'ok' : 'bad') : Math.abs(ts) >= 0.005 ? tag(`slow ${sgn(ts, 1)} ns`, ts < 0 ? 'ok' : 'bad') : zero}</td>
    <td class="num">${costCell(r)}</td>
    ${r.cost !== undefined ? `<td>${esc(r.cost)}<div class="dim">${esc(r.who)}</div></td>` : ''}</tr>`;
}
const head = (cost) => `<tr><th>Lever</th><th class="num">ENOB</th><th class="num">Conversion</th><th class="num">Area, power</th>${cost ? '<th>Cost; who decides</th>' : ''}</tr>`;

export const page = {
  id: 'levers',
  title: 'Levers',
  main() {
    return `${card('lvGap', 'Gaps and the cheapest levers that close them', '', 'wide')}${card('lvAll', 'Every lever', '', 'wide')}${card('lvRisk', 'Risks', '', 'wide')}`;
  },
  update(store) {
    const key = JSON.stringify([store.values.map((v) => [v.id, v.value]), store.ui.weightMode, store.ui.customWeights]);
    if (memo.key !== key) memo = { key, res: runLevers(store.values, store.ui) };
    const { base: b, rows, risks, forEnob, forTime, withEnob, withTime } = memo.res;
    fill('lvGap', `<div class="tablewrap"><table class="tbl"><thead><tr><th></th><th class="num">Now</th><th class="num">Needed</th><th>Cheapest levers</th><th class="num">With them</th></tr></thead><tbody>
      <tr><td>ENOB</td><td class="num">${enobTag(b)}</td><td class="num">${b.aim == null ? '<span class="dim">no target set</span>' : num(b.aim, 2)}</td><td>${names(forEnob, (r) => sgn(r.d.enob))}</td><td class="num">${enobTag(withEnob)}</td></tr>
      <tr><td>Conversion typ / slow</td><td class="num">${conv(b)}</td><td class="num">${ns(b.period)} ns</td><td>${names(forTime, (r) => `${sgn(r.d.convTyp * 1e9, 1)} ns`)}</td><td class="num">${conv(withTime)}</td></tr>
      </tbody></table></div>
      <p>Bit cycle ${num(b.cycle * 1e9, 2)} ns; ${b.decisions} decisions need ${num(b.needTyp * 1e9, 2)} ns, or ${num(b.needSlow * 1e9, 2)} ns if the slow corner must fit. The clock path (2 and 4) is <b>${num(b.clockShare * 100, 0)} %</b> of the bit cycle.</p>`,
      'Loop times 1 to 5: side panel (Wang 2026 until you enter yours). Workbench estimates, not yet the design.');
    fill('lvAll', `<div class="tablewrap"><table class="tbl"><thead>${head(true)}</thead><tbody>${[...rows].sort((x, y) => ORDER[x.cls] - ORDER[y.cls]).map(line).join('')}</tbody></table></div>`,
      'Change against the design as it is now. Ordered by cost: free, small, medium, large. Set a lever in the side panel; every page follows.');
    fill('lvRisk', `<div class="tablewrap"><table class="tbl"><thead>${head(false)}</thead><tbody>${risks.map((r) => line({ ...r, why: '', cost: undefined })).join('')}</tbody></table></div>`, '');
  },
};

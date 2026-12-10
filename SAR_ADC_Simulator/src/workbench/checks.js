// Every pass or fail of the design, with the reason in numbers and what would fix it.

import { eng, num } from './kit.js';

// The ENOB is not a check: no ENOB target is set (18 Nov). It is shown on the Budget page as two numbers.

function toleranceCheck(ctx) {
  const bad = ctx.tolNeed.filter((r) => !r.ok);
  if (!bad.length) {
    const m = Math.min(...ctx.tolNeed.filter((r) => !r.last && r.have > 0).map((r) => r.have - r.need));
    return { id: 'tol', label: 'Redundancy covers the errors', state: 'ok', value: `margin ${num(m, 2)} LSB`, limit: `need + ${num(ctx.P.decMargin ?? 0, 2)} LSB margin ≤ tolerance`, why: 'At every decision the tolerance is larger than what the fixed errors need, added up (MATLAB steps 7a, 7c and 7e): mismatch (3σ), the offset left after calibration and the unsettled part of the step before, plus the decision margin. So no code is lost. Comparator noise needs no tolerance: it only flips a decision when the residue is within the noise, and then leaves an error of about that size whether repaired or not; it is counted in the ENOB.', fix: '', go: 'sar', f: 'tol' };
  }
  const list = bad.slice(0, 4).map((r) => `decision ${r.i + 1} needs ${num(r.need, 2)} LSB (mismatch ${num(r.mismatch, 2)}, offset ${num(r.offset, 2)}, settling ${num(r.settling, 2)}) plus ${num(r.margin, 2)} margin but has ${num(r.have, 2)}`).join('; ');
  const mis = bad.reduce((a, r) => a + r.mismatch, 0) >= bad.reduce((a, r) => a + r.offset, 0);
  return {
    id: 'tol', label: 'Redundancy covers the errors', state: 'bad', value: `${bad.length} decision${bad.length > 1 ? 's' : ''} short`, limit: 'need + margin ≤ tolerance',
    why: `${list}. A wrong decision there cannot be repaired by the later steps, so codes are lost.`,
    fix: mis ? 'Mostly mismatch: a smaller radix (more redundancy) or a larger Cu. The search on SAR ADC › Weights finds a list that covers it.' : 'Mostly offset: lower the offset left after calibration, or add redundancy.',
    go: 'sar', f: 'tol',
  };
}

export function runChecks(ctx) {
  const { P, d, need } = ctx;
  const out = [toleranceCheck(ctx)];
  out.push({
    id: 'cover', label: 'Steps reach both ends of the range', state: d.cover.ok ? 'ok' : 'bad', value: `${num(d.cover.sum, 1)} LSB`, limit: `${d.cover.need} needed`,
    why: d.cover.ok ? 'The sum of the steps reaches half the codes.' : `The steps add up to ${num(d.cover.sum, 1)} LSB, but ${d.cover.need} are needed to move from mid-scale to either end; inputs near full scale clip.`,
    fix: d.cover.ok ? '' : 'Raise the first step or the radix, or add a step.', go: 'sar', f: 'cover',
  });
  const overOk = ctx.overSpare >= ctx.overNeed;
  out.push({
    id: 'over', label: 'Spare reach at the ends of the range', state: overOk ? 'ok' : 'warn', value: `${num(ctx.overSpare, 1)} LSB spare`, limit: `${num(ctx.overNeed, 1)} LSB needed`,
    why: `${overOk ? '' : 'The end codes can clip. '}The steps reach ${num(d.cover.reach, 1)} LSB from mid-scale, ${num(ctx.overSpare, 1)} more than the ${2 ** (P.bits - 1)} the range needs. That spare must absorb what moves or scales the whole result: the shift by the calibrated offset and 3σ of the sum of the step errors (${num(ctx.overNeed, 1)} LSB together). A gain error of the reference charge would need more; it is not modelled. Redundancy does not help here: it repairs decisions, not the total reach.`,
    fix: overOk ? '' : 'Make the steps add up to a few LSB more than half the codes, for example one unit more in an early step.', go: 'sar', f: 'cover',
  });
  out.push({
    id: 'cells', label: 'Memory cells per channel', state: need.m > P.memCells ? 'bad' : 'ok', value: `${need.m} needed`, limit: `${P.memCells} set`,
    why: need.m > P.memCells ? `At ±${num(Math.abs(P.steer) * (180 / Math.PI), 1)}° the longest delay is ${eng(ctx.tauMax, 's')}; that takes ${need.m} cells of ${eng(ctx.tw, 's')}, more than the ${P.memCells} there are.` : `The longest delay ${eng(ctx.tauMax, 's')} fits in ${need.m} of the ${P.memCells} cells.`,
    fix: need.m > P.memCells ? `Set ${need.m} cells, or reduce the steering range.` : '', go: 'beamformer', f: 'cells',
  });
  const small = ctx.smallest < P.cuMin - 1e-21;
  out.push({
    id: 'small', label: 'Smallest capacitor', state: small ? 'warn' : 'ok', value: eng(ctx.smallest, 'F'), limit: `PDK minimum ${eng(P.cuMin, 'F')}`,
    why: small ? `A step uses a ${eng(ctx.smallest, 'F')} capacitor, below the ${eng(P.cuMin, 'F')} minimum of the MIM device; its matching is unknown from the PDK.` : 'Every capacitor is at least the PDK minimum.',
    fix: small ? 'Use charge halving for the steps below one unit.' : '', go: 'sar', f: 'smallest',
  });
  out.push({
    id: 'dec', label: 'Decisions against the plan', state: d.decisions === P.rawDecisions ? 'ok' : 'warn', value: `${d.decisions}`, limit: `planned ${P.rawDecisions}`,
    why: d.decisions === P.rawDecisions ? 'The weights give the planned number of raw decisions.' : `The weights give ${d.decisions} decisions; the plan has ${P.rawDecisions}. Each decision costs time; the output register needs ${d.decisions} bits.`,
    fix: '', go: 'sar', f: 'decisions',
  });
  return out;
}

/** A box listing the checks of one page that do not pass, with why and fix. */
export function failBox(ctx, ids) {
  const bad = ctx.checks.filter((c) => ids.includes(c.id) && c.state !== 'ok');
  if (!bad.length) return '';
  return `<div class="fails">${bad.map((c) => `<div class="fail ${c.state}"><b>${c.label}: ${c.value} (${c.limit})</b><p>${c.why}</p>${c.fix ? `<p class="fix">Fix: ${c.fix}</p>` : ''}</div>`).join('')}</div>`;
}

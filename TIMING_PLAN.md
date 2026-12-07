# Timing plan: does one Zaan conversion fit in 25 ns?

Started 1 Dec 2026. One question for this whole page: **with Zaan's own numbers, does one conversion fit in 25 ns, and which block sets the limit?**
Everything else (MOM matching, common mode drift, memory tones, LUT calibration, ENOB target) is parked in `WHERE_WE_ARE.md`. If a topic is not on this page, it waits.

How to use it: section 6 is the to-do list; tick one box at a time. Sections 1 to 4 are the map you check against. Section 5 lists the small Cadence pieces (Frowin: simulate small parts, not the whole comparator).

Status codes as everywhere: S paper and page, D derived, A assumption, U owner decision. A paper number is a placeholder until a Zaan piece replaces it.

## 1. The budget in four lines

1. Series path: T S = t read + N cyc t cycle + t short + t rst <= 25 ns, with N cyc = decisions + 1 offset comparison.
2. One bit cycle of the asynchronous loop: t cycle = t dec + t async.
   t dec = clock rise to comparator decision; t async = decision to the next clock rise (valid detect, clock fall, reset, rearm).
3. Settling rule: t logic + t settle <= t async. The decision starts two paths at once: the logic path switches the next CDAC capacitor (t logic), the clock path resets and rearms the comparator (t async). The node must be settled when the clock rises again. Wang p. 29: "the SAR logic path should be faster than the asynchronous clock-control path to leave enough settling time for CDAC switching". Chen p. 116 delays the previous stage so its edge lands in the comparator reset phase.
4. Settling of step k: t settle,k = n k tau k, with tau k = R on C eff,k (network in `SAR_ADC_Simulator/src/zaan/model/timingBudget.js`; first step tau 1 = 2 R on C 1 C 0 / (C 1 + C 0)). n k from MATLAB 7b2: 1.0 to 3.7 tau for w design (D); binary needs ln(2^11) = 7.6 tau.

Comparator decision time in pieces (Zhang 2025, eq. 3.7 to 3.11, printed p. 25, StrongARM; S):
t dec = t 1 + t 2 + t 3, with t 1 = C P,Q V th3 / I D1, t 2 = (C P,Q + C X,Y) V th5 / I D1, t 3 = tau reg ln(dV end / dV init), tau reg = C X,Y / (gm 3,4 + gm 5,6).
t 1 and t 2 are a current discharging a capacitance (first stage); t 3 is the latch alone. A double-tail has the same shape: first stage integrates, second stage regenerates (D). Zhang defines the decision as the output reaching V DD / 2 (p. 24).

## 2. Which paper does what (check this before quoting a number)

Blocks differ between the papers. Do not move a number from one column to another without saying so.

| | Chen 2018 PhD | Wang 2026 MSc (loop from Li 2024, her ref. [2]) | Guo 2024 | Tan 2016 MSc | Zaan |
|---|---|---|---|---|---|
| Period | 33.3 ns, 30 MHz (p. 104) | 40 ns, 25 MHz clock (p. 28, 48) | 25 ns (repo note, p. 2607) | 16.6 ns, 60 MS/s (p. 30) | 25 ns, 40 MS/s (U) |
| Input | beamformer memory cells, 8 per channel, 9 channels (p. 104) | two sampling pairs, ping-pong, 1.117 pF (p. 32) | not checked | sampling capacitor 2 pF (p. 29) | memory cells, 22 per channel, 16 channels (D) |
| Reference charge | two CDACs ping-pong, current-source precharge for T int = 25 ns (p. 113) | two CDACs ping-pong, current-source precharge, T INT 35.4 ns (Table 3.1, p. 29) | one CDAC, reservoir share during the MSB, recharge T CHG = 12.5 ns (repo note, p. 2607, 2610) | precharge 1 ns in series (p. 30) | one CDAC, Guo reservoir (U) |
| Cycles | 10 bits + 1 offset comparison (p. 115 to 116, 118) | 9 or 10 bits (p. 30) | 11 comparisons (repo note) | 10 steps (p. 30) | 12 or 13 decisions + 1 offset (open) |
| Loop | self-timed, DFF pairs clocked by the comparator outputs (p. 115 to 117) | same as Li (p. 29 to 32) | not checked | budget only (p. 30 to 31) | asynchronous (A) |
| Comparator | double-tail + offset calibration (p. 117 to 118) | same as Li (p. 29 to 30) | not checked | target only | open: StrongARM or double-tail |
| Kind of number | measured chip | simulated, schematic and post-layout | measured chip | design target | |

Flags:
- Wang's "one bit cycle" (1.4 / 1.78 ns) runs from the decision to the next clock rise (Table 3.3 footnote, p. 31). It leaves out the decision time. Full loop: 1.69 / 2.15 ns (D). Li 2024 probably uses the same definition (not checked, thesis not uploaded).
- Chen p. 113 says T int = 25 ns is "5/6 of the sampling clock period". At 30 MHz (p. 104) the period is 33.3 ns, so 25 ns is 3/4, as the JSSC paper has it (p. 3056, repo note).
- Guo 2024 and Chen JSSC 2018 numbers come from notes in the repo (`timingBudget.js`); their PDFs are not in this session. Upload Guo 2024 and Li 2024 to check them.

## 3. The map: what happens when, in one conversion

### 3a. In series: these add up to 25 ns

| # | Event | What happens (follow the charge) | Zaan now | Paper | Zaan number from |
|---|---|---|---|---|---|
| S1 | Read | the 16 selected memory cells connect to the summing nodes; their charges share over cells and node parasitics | 0.10 ns (A, workbench estimate); 7 Dec: about 0.4 to 0.5 ns at ss (A: non-overlap gap + read-switch driver + node settling, CDAC not on the node yet). The read switches stay in the path of every CDAC step (τ ≈ R read · 93 fF, D) | Chen p. 107: "a short time interval reserved for the passive charge redistribution", no length | piece P3 (cell switch) + C par |
| S2 | MSB decision | comparator decides the sign; no DAC step needed | 1 cycle | Guo p. 2607 (repo note): CDAC takes its charge from the reservoir during the MSB | P4, P5 |
| S3 | Decisions 2 to N | one bit cycle each, see 3b; the last decision needs no DAC step after it | N − 1 cycles | Chen p. 115 to 116; Wang p. 29 to 32 | P1 to P6 |
| S4 | Short the nodes | summing nodes shorted, residue charge cleared, inputs at common mode | 0.27 ns (A) | Chen p. 107 to 108 (CPRST) and p. 118 | P3 (short switch) |
| S5 | Offset comparison | one more comparison at common mode; charge pump nudges the auxiliary pair | 1 cycle | Chen p. 118 | P4, P5 |
| S6 | CDAC reset | CDAC capacitors emptied before the next reservoir share | 0.20 ns (A) | Guo p. 2607, Fig. 9(b) (repo note) | P7. Check: can it run during S5? Then it leaves the series path |
| S7 | Output | if raw decisions go off-chip, the comparator outputs are buffered out as they come (no slot); a data-ready slot costs time | not in the timeline | Chen p. 107 (outputs buffered to the periphery); Tan p. 30 reserves 1 ns for DataRdy | open (U) |

### 3b. Inside one bit cycle (asynchronous loop)

Wang's numbers are the placeholders (S, schematic / post-layout, Li's loop in 180 nm).

| Part | What happens | Wang | Zaan from |
|---|---|---|---|
| t dec | clock rise to decision: first stage integrates, latch regenerates | 258 / 366 ps (Table 3.3, p. 31); 359 / 425 ps at 1/10 of the noise (Table 3.2, p. 30) | P4, P5 |
| t logic | decision to CDAC switch command: DFF pair captures, driver switches | 374 / 511 ps (Table 3.4, p. 32) | P1, P2 |
| t async | decision to next clock rise: 611 + 170 + 655 ps / 736 + 263 + 783 ps | 1.44 / 1.78 ns (Table 3.3) | P6 |
| window | t async − t logic: time left for the node to settle | 1.06 / 1.27 ns (D) | from the two above |
| t cycle | t dec + t async | 1.69 / 2.15 ns (D) | sum |

### 3c. In parallel: check that each fits, they do not add to the 25 ns

| Task | When | Must end before | Paper | Check with |
|---|---|---|---|---|
| Memory cell writes | each channel writes its next cell every 25 ns, non-overlapping clocks | a cell is read before it is written again | Chen p. 107 (S<1:8>, R k<1:8>); Yu p. 87 to 88 (pulse width, read out before a new sample), p. 106 (non-overlapping clocks) | M cells = 22, 25 ns slots (D) |
| Reservoir share into the CDAC | during the MSB cycle | end of the MSB cycle | Guo p. 2607 (repo note) | P7; workbench R RSV max |
| Halvings (LSB charge chain) | after the share, during the MSB | end of the MSB cycle | Chen p. 113: last 3 LSBs by charge redistribution | P3; timeline 0.26 ns (A) |
| Reservoir recharge | while the conversion runs | the next share | Guo p. 2610, Fig. 9(b): T CHG = 12.5 ns (repo note) | question: if it is a current for a set time, clock jitter enters the reference as in Chen eq. 5.6 (p. 113) |
| Offset charge pump update | after S5 | the next offset comparison | Chen p. 118 | small |

## 4. Where we stand (1 Dec)

Allowed full bit cycle, with the 0.57 ns of S1 + S4 + S6 (A):
- 12 decisions + offset, 13 cycles: (25 − 0.57) / 13 = **1.88 ns** (D)
- 13 decisions + offset, 14 cycles: (25 − 0.57) / 14 = **1.75 ns** (D)
- 12 decisions, no offset comparison in that conversion, 12 cycles: **2.04 ns** (D)

Prior art per full cycle: Wang 1.69 ns schematic, 2.15 ns post-layout (D from S); Tan 1.46 ns target (budget, not measured); Guo at most 25 / 11 = 2.27 ns; Chen at most 33.3 / 11 = 3.03 ns.
So Zaan needs 13 to 14 cycles where Guo fits 11: each cycle about 17 to 23 % shorter than Guo's average (D). Wang's post-layout loop does not fit.

If the loop is squeezed to 1.88 ns with Wang's post-layout t dec and t logic, the settling window is 1.88 − 0.37 − 0.51 = **1.0 ns** (D). With the worst step at 3.7 tau (7b2, D): tau <= 0.27 ns. Binary at 7.6 tau: tau <= 0.13 ns.

## 5. Small Cadence pieces

Each piece answers one question with a small schematic. None of them is the whole comparator. Corners: TT first; SS and FF once the TT number is in.

| Piece | Schematic | Stimulus and measurement | Number it gives | Fills | Time |
|---|---|---|---|---|---|
| P1 Gate delay unit | PDK inverter chain, fan-out 4 | step in, measure delay per stage | FO4 delay: the ruler for all logic estimates | 3b t logic, t async (estimate) | half a day |
| P2 Decision to switch | ideal edge, then DFF (standard cell first), buffer, load = gate of one CDAC switch (from P3) plus the output buffer if raw decisions go off-chip | edge in, measure delay to the switch gate at 50 % | t logic | 3b, compare 511 ps | 1 day |
| P3 One switch, one capacitor | NMOS and transmission gate, source at the node common mode; C = largest CDAC step, then C M = 280 fF, then the short and reset switches | step the gate, sweep W; measure tau (63 %) and the charge injected | R on(W), injection(W) | S1, S4, S6, 3b window, 3c halvings | 1 day |
| P4 Latch alone | two cross-coupled inverters with reset, loaded with their own output capacitance | start from a small imbalance dV init, measure time to V DD / 2 against ln(dV init) | tau reg (slope) | t 3 of t dec | half to 1 day |
| P5 First stage alone | input pair and tail integrating onto its nodes (double-tail first stage or StrongARM input pair) | clock it with dV in from 0.05 mV to 10 mV; measure time to the latch threshold and the voltage gain built up | t 1 + t 2 and the gain, so dV init = gain dV in | t 1, t 2 of t dec | 1 to 2 days |
| P6 Clock path | valid detect (gate on both outputs), delay cells, comparator clock; comparator replaced by an ideal source | measure decision to next clock rise | t async | 3b | 1 day |
| P7 Reservoir and reset switches | P3 switches on the reservoir and CDAC | share settling and reset settling to 0.5 LSB | R on needed for S6 and the share | S6, 3c | half a day |

Then on paper: t cycle = t dec (P4 + P5) + max(t logic (P2) + n tau (P3), t async (P6)). Compare with 1.88 ns and 1.75 ns.

## 6. Order of work

Phase 1: map and targets (paper, 1 to 2 days)
- [ ] 1a Redraw the timeline with every cycle split into t dec, t logic, window, t async (Wang placeholders, labelled as such)
- [ ] 1b Check the parallel tasks of 3c on paper: write and read slots of the memory cells, share and halvings inside the MSB cycle
- [ ] 1c Set a starting split of 1.88 ns (A), like Tan eq. 2.29 to 2.30 (p. 31): for example t dec 0.4 ns, t logic 0.5 ns, window 1.0 ns
- [ ] 1d Upload Guo 2024 and Li 2024; check the repo notes of section 2

Phase 2: digital pieces (get the Cadence flow going, 1 to 2 days)
- [ ] P1 gate delay unit
- [ ] P2 decision to switch

Phase 3: switch pieces (1 day)
- [ ] P3 one switch, one capacitor: R on and injection against W

Phase 4: comparator in pieces (2 to 3 days)
- [ ] P4 latch alone: tau reg
- [ ] P5 first stage alone: t 1 + t 2 and gain
- [ ] Hand-combine: t dec at dV in = 1/10 of the noise target, compare with Wang 366 / 425 ps

Phase 5: loop and checks (1 to 2 days)
- [ ] P6 clock path: t async
- [ ] P7 reservoir and reset switches

Phase 6: answer on one page (1 day)
- [ ] Fill sections 3 and 4 with Zaan numbers; say which block sets the limit
- [ ] Feed the decisions below; only then the full comparator in Cadence

## 7. Decisions this plan feeds (owner's)

- 12 or 13 decisions (13 or 14 cycles)
- Redundancy for settling: yes if the window needs a switch that is too large (injection, parasitic C, driver)
- Offset comparison in every conversion, or only in some (option, A: saves one cycle in those conversions, slower offset tracking)
- StrongARM or double-tail
- Raw decisions off-chip, or an output register with a data-ready slot (S7)
- CDAC reset during the offset comparison (S6 out of the series path)

## 8. Budget refinement (7 Dec, D; numbers local)

- Short (S4) as the "settling" of the last cycle: after the last decision the logic commands the short while the comparator resets, so it costs only max(0, t5 + t short - (t2 + t3 + t4)), not t short.
- Read (S1) inside the reset after the offset look: the CDAC is not on the node and the comparator is resetting anyway, so the next frame's read can run there; it costs max(0, t read - (t2 + t3 + t4)). Needs the first CMP CLK rise gated by "read done" (A, logic to check).
- Then: comparator budget per cycle t1 + t3 = (25 ns - spare - leftovers) / (N + 1) - (t2 + t4), and switch budget τ <= (t2 + t3 + t4 - t5) / k, with k the longest settling in τ that the weights need (binary 7.6; with redundancy smaller). Redundancy relaxes τ (the switch), not the bit cycle.

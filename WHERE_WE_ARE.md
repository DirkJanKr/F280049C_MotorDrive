# Where we are (updated 10 Dec 2026)

One page. Tick a box when done. If you get lost: come back here.
The same list with links to every page and script: workbench page Progress (first page, `#progress`).

## New (10 Dec): noise budget in three groups; matching values fixed

- Noise budget (workbench, Budget page): three groups. Noise (quantisation, comparator at the last decision, kT/C of the memory cells, CDAC precharge kT/C) and tones (read-slot gain, extra charge per memory cell, placeholder) are totalled; not set (switch noise, sampling jitter, jitter on the reservoir refill time T CHG) is shown but in no total.
- Two ENOBs: noise only 9.70, noise + tones (what an FFT measures) 9.42 (workbench estimates, not yet trusted). No ENOB target; the aim of 9.5 and the pass or fail marks are gone.
- Comparator noise default 100 uV rms (was 50 uV). Output switch: 12-bit raw out (default) or 10-bit word. T CHG 12.5 ns (Guo 2024) replaces the Chen T int share in the budget.
- Test `test/budget-matlab.test.mjs`: memory kT/C, CDAC kT/C and comparator lines within 5 % of MATLAB steps 03 and 20.
- Matching values fixed in the workbench: MIM pair 0.05 um (silicon, foundry), A C MIM 0.050, MOM fm4m1 0.034 (baseline) and 0.101 (worst case) per sqrt fF. The 27 Nov stand-in is no longer a case.
- [ ] Owner: `zaan_constants.m` still has ENOB_aim = 9.5 (step 07) and A_C_mem = 0.0499 (PDK Fig. 16) against the foundry 0.05.
- [ ] Owner: params.js (the old app) still has the old defaults; update or retire it.

## New (9 Dec): numbers not NDA; MATLAB and workbench on the same values

- Owner, 9 Dec: the foundry coefficients, Monte Carlo results, MOM cells and own Cadence delays are not under NDA. They moved from `zaan_local.m` into `Zaan_MATLAB/steps/zaan_constants.m`; `zaan_local.m` is now for local experiments only. `run_all_steps` gives the same printout as before (only the w_design line changed).
- MOM matching: the measured fm4m1 data are the values to use (owner): A C 0.1011 (worst case, design value) and 0.0337 (baseline) per sqrt fF.
- C M is not set (owner): it follows from the new CDAC, alpha and the LSB per unit. 270.4 fF stays as the working value (4 LSB per unit).
- Workbench defaults now equal the MATLAB: C M 270.4 fF, C u 16.9 fF (fm4m1), 4 LSB per unit, MOM worst case (density 0.454 x MIM from the fm4m1 area), 7.6 tau, the 12b list 208 156 80 40 20 8 8 4 2 1 1, comparator Li 2024, clock and logic paths from own Cadence, slow factor 1.44. Timing page: 12 decisions fit at slow. Tests that check numbers at the old defaults pin them (`test/legacy.mjs`, PRE_9_DEC); coupling baseline regenerated.
- Supervision: Yannick is the official supervisor; Frowin the daily technical supervisor.
- Merged project state for the claude.ai project: scratchpad `Zaan_master_state_9_Dec_2026.md` (not in the repository).

## New (8 Dec): review storyline, C M from the CDAC, transducer spread

- Review: the owner's order of the design story is in `REVIEW_STORYLINE.md`. The current deck (4 Dec, local) is with the owner; a new session gets it as an upload and maps its slides onto the storyline.
- C M follows from the CDAC, not from the memory (D, MATLAB estimates, not yet trusted). One unit carries n u = 128 C u V REF / (C M V FS) LSB, so C M = 128 C u V REF / (n u V FS). n u must be a power of two (halving). The tail below the last unit step leaves 1 LSB of tolerance whatever n u is; at the worst-case MOM coefficient 8 LSB per unit leaves about a quarter of the offset buffer of 4 LSB per unit, and 13 decisions do not help (runs local). The lowest V REF at alpha >= 1 is 0.5 V, which is also where a plain NMOS switch is strongest. So C M = 32 C u V REF / V FS (value local).
- [ ] Owner: confirm 4 LSB per unit, or rerun with the foundry baseline coefficient (8 LSB per unit could then hold, half the memory).
- Doubling V REF and C M: same CDAC, double memory area, four times the reference energy, and 1.0 V is a weak point for plain switches (both NMOS and PMOS overdrive about 0.2 to 0.3 V near mid-supply, generic V TH, A). Not worth it.
- The CDAC precharge switch to V REF is speed-critical: the reset slot is about 0.2 to 0.57 ns (A), so R <= t pre / (15.2 C k) per switch (two switches in series).
- Transducer (Xiaoxi, PMUT engineer, 8 Dec, personal communication from an internal report; A): centre frequency CV 1 to 2 %, transmit sensitivity CV 17 to 36 % for different process splits; receive sensitivity not found, assumed similar. Consequences (D): clutter floor under the beam sigma g² / N ch = -27 to -21 dB; memory gain tones (about -55 dB even at 1 % cell mismatch) are far below, so no scrambling for gain tones and no larger C M for matching. The offset pattern from switch injection (0.16 fC per cell, step 05) stays. Centre frequency spread: phase error about 2 to 5 degrees (Q about 2, A), small next to whole-sample delay rounding.
- [ ] Ask Xiaoxi: is the CV over the elements of one array or over a wafer? Which split is ours? Can the report be cited?
- Flag: `zaan_constants.m` (C M comment) says the mismatch tones keep the cell this large; the 8 Dec derivation says the CDAC sets C M. Fix the comment when 4 LSB per unit is confirmed.
- [ ] Cadence, piece C: one CDAC step (already precharged) joined in parallel or antiparallel to the comparator nodes by its switch pair; settling within t2 + t3 + t4 - t5, and the charge the pair adds. Setup to be agreed with the owner first.

## Done: gm/ID slides (ET4252 deck, `gmid_all.pdf`)

- [x] Slides 7 to 10: DC sweep, lookup tables, `look_up` function
- [x] Slides 12 to 20: cost of gm, gm/ID, fT, gm/gds, VDsat
- [x] Slides 21 to 28: design flow, sizing a differential pair (your input pair)
- [x] Slides 29 to 31: gm/ID x fT peaks in moderate inversion (12 to 18 1/V)
- [x] Slides 32 and 33: find the course scripts (techsweep, look_up); need a Spectre setup
- Skip slides 34 to 87 (OTA, feedback, OTA noise, project). Slide 58 only: 1 % settling = 4.6 tau.

## Reminder (25 Nov)

- [ ] Remove the two MOM test capacitors, sources and ground from `zaan_analog / sub_ana_rx_adc_abf` after the Monte Carlo (do not check them in). Next time build tests in the TB library.

## New (25 Nov): MOM matching

- PDK Monte Carlo (MOM, mismatch only, 200 points): A C is below the binary limit for C DAC 2.24 pF (value kept in `local-data/`, NDA). Chen 2018 uses MOM for the CDAC (symmetric plate parasitics, p. 3055).
- [ ] Check: twice-larger cap gives the same A C; same Monte Carlo for MIM (where does 0.0499 come from?)
- [ ] Rerun steps 5, 7b and 8 locally with the PDK A C: fewer tolerances? calibration still needed? (no calibration means no second rounding)
- MIM Monte Carlo: matches worse than MOM (value local).
- [ ] Rerun step 2b (memory tones) locally with the PDK MIM A C: the budget uses 0.0499; if MIM is worse, the tones are larger than -65.6 dBc. MOM memory cells would lower the tones (tones scale with A C squared), at an area cost.
- [ ] Decide (owner): MOM for the CDAC; memory cells MIM or MOM
- 27 Nov: workbench and MATLAB now use A C = 0.0103 for the MOM CDAC (U, stand-in, not the PDK value) and 0.0499 for MIM memory cells.
  Step 5: binary σ DNL 0.11 LSB, no missing codes, binary needs only 1.0 pF. Step 7b: still 12 decisions down to 3.2 τ.
  Redundancy now pays for: settling time (conversion 8 to 38 % shorter than binary, for r = 10 to 2), absorbing up to about 5 mV raw comparator offset (binary 0.98 mV), cheaper early decisions.
  Flag (2 Dec): the 8 to 38 % assumes settling in series after each decision (time table). In Chen's asynchronous loop the settling overlaps the clock path (window = numbers 2 + 3 + 4 - 5); as long as it fits the window, redundancy shortens nothing. It then shrinks the CDAC switch (about half the width for the largest step), and every extra decision costs a whole bit cycle.
  Shrinking MOM memory cells: bottleneck is fixed charge per cell (switch injection, placeholder 0.16 fC) and the second rounding (smaller CDAC units); power barely drops.

## Parked (27 Nov, pick up later)

- [ ] Step 8 in Octave with the MOM A C; per-step waits (7b2) with the new weights; republish the workbench
- [x] Why the calibrated ENOB dropped with MOM: the design weights are already exact (ENOB 9.81 on one chip); the calibrated weights rounded to 10 bits bring back the second rounding (9.39). With MOM: no weight calibration, or raw decisions out
- [ ] Comparator offset Monte Carlo: below about 5 mV (3σ), the offset calibration could go
- [ ] Cell switch Monte Carlo: injection per memory cell (the bottleneck for smaller MOM cells)
- [ ] PDK MIM figure (0.0499) is in values.js and zaan_constants.m: NDA check

## To check: common mode drift during the conversion (30 Nov, from Chen 2018 p. 3058)

- Chen: the low DAC precharge reference makes the comparator input common mode fall a little with every step, so the offset differs per bit (bit-dependent dynamic offset). He calls it negligible because his calibration runs at the final common mode and the drift is small.
- Mechanism (D): each DAC capacitor joins the summing node with its own common mode, V CM,k = (C node,k-1 V CM,k-1 + C i V CM,DAC) / (C node,k-1 + C i).
- Flag for Zaan (D): with alpha = 1 the DAC equals the memory capacitance, so if the DAC capacitors arrive with a different common mode than the input, the final common mode lands halfway between the two. Not small. Check which common mode the DAC capacitors carry after precharge from the reservoir.
- Option: precharge the DAC capacitors symmetric around V CM,in (costs a reference referred to V CM). Also feeds the comparator choice (offset against input common mode).

## Flag (1 Dec): MOM matching may be far worse than the PDK Monte Carlo

Reply from the analog team: MOM matches about 2x better than MIM at the same capacitance, not about 30x as our PDK Monte Carlo shows. PDK coefficients are optimistic (only device mismatch, no other effects); in their experience silicon offset is about 1.5x the simulation, so they design with 1.5 to 2x the PDK coefficient.
- Consequence (D, formula B, C DAC 2.24 pF): 3 sigma DNL = 32 A C [LSB]; below 0.5 LSB needs A C <= 0.015 per sqrt(fF). With "MIM / 2, times 1.5 to 2" the CDAC fails (about 1.1 to 2.3 LSB): redundancy for matching (and calibration) is back on the table. The 18 Nov conclusion "redundancy not needed for matching" is at risk.
- Memory cells: MOM would gain only about 6 dB of tones over MIM, not about 30 dB. With the margin, MIM tones rise 3.5 to 6 dB. Digital read-slot calibration stays the robust route.
- To settle: ask whether the PDK MOM mismatch model is based on silicon; find measured MOM matching in literature; until then design the CDAC so that both cases work.
- Answer (2 Dec, from the foundry via the team): the MOM mismatch model is predictive, not based on silicon, and considered very ideal (hence the 30x); the MIM model is based on silicon. The foundry advises a baseline and a worst-case MOM coefficient (values in local-data, NDA). At the same capacitance MOM then matches between about 2x better (baseline) and 1.5x worse (worst case) than MIM, and needs more area. Agrees with Xiaohan's experience.
- Decision (U, 2 Dec): keep redundancy and calibration in the CDAC; memory capacitors stay MIM.
- Workbench check (D, workbench estimate, not yet trusted): binary fails the DNL at both coefficients; w_design still leaves room at every decision (longest wait about 3.3 tau at baseline, 4.3 tau at worst case, was 3.2). To do: put the advised coefficients in values.js and zaan_constants.m locally (NDA) and rerun MATLAB steps 5, 7b and 8.

## Done (8 Dec): weights for the errors we do not know yet (MATLAB step 12b)

- The comparator offset is now written as the output offset s in LSB, as papers measure it: Chen 2018 measured about 6 LSB before his background calibration and -1 LSB after (p. 123, S). s_os = 2 LSB after calibration (A). In the model v_os = s Q LSB / C end.
- Range check fixed in steps 12 and 18: the whole shift s counts (Rabuske eq. 4.63), not only the offset part at decision 1. The standard list therefore copes with about half the offset we thought (public stand-ins: 2.7 LSB, 1.3 mV).
- New step 12b and `chosen_weights.m` (owner chose the search list): the list with the largest offset buffer, every step 7.6 τ. Built from the bottom, every step as large as all decisions allow; bisection on the comparator offset voltage; then the top steps as small as that offset allows. Public stand-ins: 168 160 96 48 24 16 8 4 2 1 1, 13.2 LSB (6.2 mV), 1.5 % more CDAC capacitance. Local list and numbers in `steps/local_run.txt`. Steps 10 to 21 use it. MATLAB estimates, not yet trusted; the search is greedy and not proven best.
- Settling gets what is left: step 12b prints the shortest wait per decision; one wait for all is set by the decision with the least room (step 17).
- [ ] Owner: is s_os = 2 LSB a fair value after calibration? Does the ADC power down between receive windows (Chen's calibration needs about 120 cycles to settle, p. 123)?

## Done (8 Dec): MATLAB steps rewritten as one readable story

- `Zaan_MATLAB/steps` now reads s01 to s21 in story order (specification, memory cell, CDAC size and noise, redundancy and weights, proofs, switches, offset, parasitics, everything together). Every header says where we are, the question, how we got here (dates, decisions), the values with status, and what you should see. Old to new names: `Zaan_MATLAB/DESIGN_FLOW.md`.
- Run everything with `run_all_steps` (was `run_cdac_flow`). Numbers checked against the old flow, local and public: identical. Steps after 12 use `standard_weights.m`, not `w_design` (public numbers from step 10 on change for that reason).
- Parked: `parked/p1_wait_per_step.m`, `parked/p2_weights_by_search.m`. Finding (D): the 23 Nov search no longer gives 200 160 80 40 16 16 8 4 2 1 1 with today's assumptions (CDAC MOM, offset 1 mV); the workbench default list rests on old assumptions.
- `zaan_local.m` keeps working; its `w_design` line is no longer used by the steps.

## Done (7 Dec evening): MATLAB CDAC flow, simple model, 12 decisions

- Owner: no wait per step. Simple model first: every step settles 7.6 tau; non-standard parts only after a decision (7b2 parked).
- `run_cdac_flow` in `Zaan_MATLAB/steps`: 3, 5, 6, 7a, T, 7b, 9a, 9b, 7c to 7h, 8. Output in `steps/local_run.txt`, weights in `zaan_local.m` (both NDA, git ignored, only on the machine that made them). MATLAB estimates, not yet trusted.
- 7b: binary plus two redundant steps (the halving tail's second 1 LSB step, and one binary step used twice); no search. 9a: R on per step at 7.6 tau. 9b: leftover per decision; one shorter wait for all is set by decision 2 (after the MSB step).
- Step 8: output word 12 bit for now (owner); rounding to 10 bit parked.
- [ ] Switch sizes: papers give no CDAC switch widths. Textbook 180 nm estimate says the MSB switch is tens of um wide: fine as a transistor, but its gate load is a few times the 50 fF assumed in t5. Next: R on x W of one NMOS at ss in Cadence, then the real t5 load.
- [ ] t5 path (7 Dec, D): the bit register is a DFF with D tied high, so it only acts as an edge-triggered set, and it is the largest piece of t5. Next: in Cadence, replace it with a set-reset latch of two NAND2 cells (the gate output is already the active-low set) and measure t5 again. The saving can go to the window or to the round (12 or 13 decisions).
- [ ] t5 end point (7 Dec, A): t5 is measured to 50 % of VDD at the switch gate, but an NMOS switch with its source near 0.9 V only conducts from about V node + V T. The 9a switch estimate also left out the body effect (textbook V ov about 0.24 V instead of 0.4 V, so about 1.7 x wider switches). Check window and R on at the same corner, including a low supply.
- [x] Step 7f (now step 18): the offset limit includes the range (8 Dec).
- [ ] Later: read switches and the earlier steps' own switches in the settling loop; how to spend the leftover (settling, offset or noise).

## Plan this week (7 Dec): does it fit in 25 ns? Estimate before building the comparator

Owner, 7 Dec: less time on the review deck (freeze it; add the timing verdict on Thursday). Goal by Thursday: a yes or no on whether 12 (or 13) decisions + 1 offset comparison fit in 25 ns at ss, with a comparator at the noise target. Build the comparator only if the estimate says yes with margin.
Fit: t read + t short + t rst + (N + 1) t cycle + spare <= 25 ns, with t cycle = t1 + max(t2 + t3 + t4, t5 + k τ).
Approach (owner, 8 Dec, U): fill the frame at ss first, t round = (25 ns - t read - t short - t spare) / (N + 1); then make t1 (at the noise target) and t5 as short as possible; the rest is the window: window = t round - t1 - t5. t2 + t3 + t4 only fill the round (add a delay in the clock path up to t round - t1). Close the loop: window, τ, switch width, gate load, t5.
- [ ] 1. Allowed comparator time at ss: fill in the measured orange (2, 4) and blue (5) paths, solve for the t1 + t3 that is left (numbers local).
- [ ] 2. Can a double-tail reach that t1 at 50 to 100 µV? Scale from Li 2024 (hand estimate). Check two couplings: the bigger input pair adds capacitance to the summing node (smaller voltage per LSB), and the bigger clocked devices load CMP CLK (orange path slower; parked item E2 comes back).
- [ ] 3. Piece C: one CDAC switch, R on at ss, τ, does k τ fit the window.
- [ ] 4. Pieces D and F: t read estimate; spare at ss (about 1 ns) or a timeout at the frame edge.
  7 Dec (D): during the read the CDAC is not on the node, so the node (parasitic only, about 0.2 pF, A) settles fast, τ ≈ R read · 12 fF; t read is set by the non-overlap gap and the read-switch driver, about 0.4 to 0.5 ns at ss (A). Chen 2018 PhD p. 107 confirms the read interval exists ("a short time interval reserved for the passive charge redistribution on the joint memory cells") without a length, and that the cells stay joined during the readout. So every CDAC step also pushes charge into the 16 cells through the read switches: τ ≈ R read · 93 fF, 13 times per conversion, sharing the 40 to 50 ps τ budget at ss with the CDAC switch. Piece C testbench: one CDAC switch plus 16 cells behind their read switches.
  Note: the 0.57 ns "t read" in the timing tool is read 0.10 + short 0.27 + CDAC reset 0.20 (TIMING_PLAN 3a), all end phases together.
- [ ] 5. Verdict table: N = 12 and 13, tt and ss, schematic and with a layout factor (A). Green: start the comparator. Red: list the other architectures with their cost.

Meeting Frowin (7 Dec, U): 12 decisions fit, 13 not (estimate with Li's comparator × 1.44 at ss; D). Comparator later. Next: CDAC weights in MATLAB with the worst-case MOM coefficient for 12 decisions; from them the switch size per step, where redundancy allows fewer or smaller switches and where not. That also gives the real load of the blue path (t5).
Chen 2018 PhD pp. 115 to 116 (S): each bit has a DFF pair with an enable; one DFF senses the rising edge of CPout+, the other of CPout-; the first edge disables the pair and the captured bit is frozen to switch its DAC element. Both outputs start low, so the element starts disconnected; one output closes the straight switches, the other the crossed ones (A, the switch count per output is not in the text). The previous stage's output is delayed to arrive in the comparator reset.
Flag (7 Dec): timing says 12; MATLAB step 8 says 12 with an on-chip 10-bit LUT gives missing codes. With 12: raw decisions out (conflicts with the 10-bit output rule), or accept the second rounding (ENOB about 9.3 to 9.4), or weights close to whole numbers. Owner to decide.

## Plan (3 Dec): to the architecture review (about 12 Dec)

Owner, 3 Dec: timing first, before the MATLAB models; settling stays at the full 7.6 τ until we know whether the extra decisions fit; no reason expected why the CDAC fails with the new matching, so question 1 moves to later.

Timing today, to show the professor at the end of the day. Two conditions close the loop: fit, t read + (N + 1)(t1 + t2 + t3 + t4) <= 25 ns; settle, t2 + t3 + t4 - t5 >= 7.6 τ. Together: bit cycle >= t1 + t5 + 7.6 τ, so the comparator (1), the blue path (5) and the CDAC switch (τ) set the speed; the clock path only has to be long enough.
- [x] A. Orange path (2 and 4) measured again in the E5 testbench at tt and ss 85 °C, same corner as number 5; own slow factor from these runs (numbers local). E1 superseded.
- [x] B. Blue path, number 5, in Cadence (`TB_sub_ana_rx_adc_logic2`: bus inverter, NAND3 clock gate stand-in, DFF, INV X2 + X8 driver, cl 50 fF): tt and ss 85 °C, numbers local. Bus driver X1 → X4 was the big lever (bus piece about 2.6 times faster); CPOUT → Q then within about 10 % of Wang's schematic value. Wang's 511 ps stops at the DFF output, without the switch driver. Next: sweep cl once the switch size is known (piece C).
- [ ] C. One CDAC switch: R on × W at the node common mode; τ and width for 7.6 τ
- [ ] D. What happens in t read (now 0.57 ns, A): read-in settling of the memory cells, node short, CDAC precharge in parallel
- [ ] E. Comparator at our noise target: how t1 and t3 move from Wang's (hand estimate; Cadence after the review)
  3 Dec: Li 2024 uses the same double-tail comparator: t1 276 ps at LSB/2 and 367 ps at 1/10 σ, reset 80.5 ps (schematic, tt; post-layout 310, 431 and 137 ps; pp. 31 to 32), at 184 µV noise, about 4 times our 50 µV (A). With his times 13 decisions fit at ss on schematic; after a layout slowdown like his (A) only 12 (numbers local). Our noise at his speed costs about (184 / 50)² ≈ 14 times his node capacitance and current (D, first order).
- [ ] F. When time runs out (slow corner, metastable decision): what the loop does (Chen, Wang)
  3 Dec (D): inside a bit a slow decision breaks nothing (the window has no t1 in it); the conversion shifts and the last looks are cut at the frame edge. A cycle filled to 25 ns at ss leaves the slow tail no room: keep about 1 ns spare at ss, or make the cut harmless (timeout at the frame edge, offset look last; check where Chen puts it, p. 3058). Owner to decide.
- [ ] G. Own numbers in the workbench (locally); one page for the professor
  3 Dec: deck for the professor made (11 slides, local because of NDA numbers); slide 2 compares MOM and MIM at the same capacitance from the own Monte Carlo, so no MOM density needed. The MOM density 0.25 × MIM (27 Nov, A) is questioned by the owner: value to confirm. Workbench numbers still to do.
- 3 Dec (D): bit cycle = t1 + max(t2 + t3 + t4, t5 + k τ): the gate loop or the charge path, whichever is longer. With Li's fast reset the charge path is the longer one. Redundancy (smaller k) can then shorten a look, never below the gate loop, and the extra looks still cost more than they save.

Later: question 1 (MATLAB with the foundry cases), question 3 (where the bits are combined), review page.

4 Dec: the review is on Fri 11 Dec. First investigation in `REVIEW_PLAN.md`: what is new since 18 Nov, outdated slides, proposed deck, measurement points with sources (Chen, Tan, Wang).
4 Dec: review deck redone on feedback: 56 slides (46 main, backup index, 8 backup). The size story is back in its 18 Nov order (704 cells, conventional sizing, smaller, DNL fails, redundancy, tolerance, calibration, charge halving, each step, α = 1) with corrected numbers: the DNL formula uses 512, not 1024, so the 18 Nov 94 pF was four times too large. New: MOM and MIM choice, DNL values, two ladder slides on the second rounding, plan to tape-out as block order, questions at the end, timing at the end as current research. Local only, never committed; all 139 claims with status in `REVIEW_ACCURACY.md`. Own simulation (scratchpad `analysis.py`): with 12 decisions and an on-chip LUT the rounding raises the error power from 1/12 to about 1/6 LSB² and gives missing codes in many chips; 13 decisions or raw output avoid it. Flag: with the foundry baseline, binary without calibration scores better than 12 decisions with an on-chip LUT (D, to check).

## Structure (2 Dec evening): three questions, in this order

1. Does the CDAC still work with the real matching? MATLAB steps 5, 7b and 8 with the foundry's baseline and worst-case MOM coefficient (values local). Decide baseline or worst case (worst case if it costs little).
2. How many decisions fit in 25 ns? Set by the comparator plus the clock gates. Rough (D, comparator from Wang): typical about 16 decisions, slow about 11 (+1 offset). Then 12 or 13, and whether the ½ LSB steps are worth their decisions.
   - After the MATLAB redo (owner, 2 Dec): the blue path down to gate level, one problem per session, at an easy pace: (1) bus inverter and DFF clocked by the decision, (2) the window (clock gate: D and EN), (3) CP and CN to the switch driver, (4) the handover (EN closes, δ opens the next stage during the reset). Then its delay (number 5) in Cadence with standard cells, which replaces Wang's 511 ps in the settling window.
3. Where are the bits combined and corrected? On chip (adder, LUT in OTP) or raw 12 to 13 bits off chip; what the IQ demodulator takes. After 1 and 2.

- Before the architecture review (about 12 Dec, Smart Ultrasound group): test options (where and why); one page of decisions and open questions; ask whether on-chip calibration is wanted as a thesis block.
- CDAC details, later: MOM or MIM (MOM has symmetric plate parasitics, Chen p. 113; MIM with common centroid and its unit size), halving parasitics and mismatch, charge injection (dummy switch), common-mode errors.
- Ideas, parking: element-level enable and calibration in the beamformer (US group); mismatch tones counted as noise for AI-read data; workbench update after the MATLAB redo.
- Workbench review (2 Dec, published version 28): only the values that drive a page are in its side panel, each with its effect; Timing page is a learning page; Matching page leads with the foundry cases (default foundry baseline); outdated cards hidden. Findings and next rework in backlog items 33 and 34.
- Levers (2 Dec, late; workbench estimates, not yet trusted): new page Levers (Overview) runs every candidate setting through the whole model. Two gaps: ENOB 9.25 against 9.5, and with Wang's loop times 12 decisions do not fit in 25 ns (28.5 ns typical, 39.9 ns slow). The clock path (2 and 4) is 71 % of the bit cycle, the comparator (1 and 3) 29 %. Cheapest levers: for ENOB, 11 output bits (+0.21) and read-slot gain calibration (+0.12), together 9.62; for time, a clock path with fewer gates (−4.9 ns, the −25 % is an estimate) and the offset comparison during transmit only (−2.1 ns). At 10 output bits the ceiling is 9.29 bit even without comparator noise. Owner decisions this raises: 10 or 11 output bits (rule says 10); read-slot calibration; offset comparison every conversion (23 Nov) or during transmit only (new choice in the workbench). Your own Cadence times for 2 and 4 go in the side panel (locally) and shrink the time gap.
- Workbench updated (2 Dec evening, published): Timing page shows the bit cycle from numbers 1 to 5 and the decisions that fit (defaults Wang post-layout; put your own Cadence numbers in the side panel, locally); MOM matching case choice (stand-in default until the MATLAB redo; foundry baseline and worst case one click away).

## Today (2 Dec): one block at a time, side ideas to the parking list

- [ ] Block 1, Cadence set up: testbench in TB_analog (`tb_sar_clkpath`), the chip's 1.8 V standard cell library, the four schematic fixes, check and save clean. Done when the netlist shows the right supply nets.
- [x] Block 2, first simulation: testbench `TB_zaan_digital / TB_sub_ana_rx_adc_logic` works (gate delays add up, corner verified, tt and ss 85 °C measured; numbers kept local, NDA). Databook typical agrees with the simulation; the databook slow folder is harsher than ss 85 °C 1.8 V (parking list: its operating conditions). Design uses the simulation.
- [ ] Block 3, every transition: orange loop edge by edge from the waveforms (done, five nodes plotted); blue loop from Wang Fig. 3.11 and Chen Fig. 5.9 (to send). Done when one bit cycle can be told without notes.
- Learned this morning: Chen Fig. 5.10 puts an inverter between each latch node (Out) and CPout, so CPout loads are ordinary chain sizing; CLK_CP drives M9, M7, M8 and the inverter for M12 (estimate 20 to 35 fF, D with placeholder sizes); noise sets C Di, small Out is a pure win; drive strength: about 4 times its own input per stage is fastest.
- [ ] Block 3b, experiments in the testbench (ss 85 °C, numbers 2 and 4 each time):
  - [x] E1 realistic CPout (numbers local): pulse, INV X1 (comparator output inverter), CPout with AND2, INV X1 (DFF array stand-in) and 5 fF wire
  - [ ] E2 CMP CLK load 20, 35, 50 fF against driver INV X2, X4, X8 (parked 2 Dec: rough estimate first)
  - [ ] E3 X0 instead of X1 on CPout (if time)
  - [ ] E4 AND2 output on NAND3 A1 instead of A3 (if time)
- [ ] Block 4, comparator speed against noise (paper): noise fixes C Di (Razavi eq. 15), speed costs tail current; Wang 188 µV to 100 µV needs C Di x 3.5 (D). Done when it fits in two sentences.
- Only if done: clock path version B (NAND4 + INV X8).
- Parking list: outer controller, offset calibration stage, StrongARM or double-tail, CPOUT polarity (Fig. 3.9), blue path sizing, slow 125 °C corner.

## Now (1 Dec): timing plan in `TIMING_PLAN.md`

The plan below is worked out in `TIMING_PLAN.md`: the map of every event in 25 ns with sources, and small Cadence pieces instead of the full comparator (Frowin).
Flag (D, from Wang Table 3.3, p. 31): Wang's "one bit cycle" 1.78 ns leaves out the decision time; the full loop is 2.15 ns post-layout. 13 cycles then take 28.5 ns, not 23.7 ns. Allowed: 1.88 ns per cycle (13 cycles), 1.75 ns (14 cycles).

## Plan from 1 Dec: redundancy for settling, yes or no (top down)

Question reframed: is the time per decision limited by the comparator or by the DAC settling? Settling can be bought with switch size (tau = R on C), at the price of injection, parasitic C and driver; the comparator cannot (noise, time and power are tied). Redundancy is the alternative to a too expensive switch.
1. Count what is in series in 25 ns: read, N decisions, 1 offset comparison, end phase. Allowed t cycle = (25 ns - end phases) / (N + 1), about 1.8 ns for N = 12. Precharge, halvings, reservoir recharge run in parallel: check only.
2. Critical block first: comparator time at the own noise target (hand: Razavi eq. 1, 13 to 15; then Cadence, Chen double-tail), plus logic delay.
3. Window left = t cycle - t comp - t logic (settling overlaps the comparator reset). Required tau = window / 7.6, R on = tau / C u. Acceptable switch: no redundancy for settling. Not acceptable: redundancy (3 to 4 tau early).
4. Check the parallel tasks fit (share and halvings within read + MSB; reservoir recharge within the period).
Papers give method and order of magnitude (1.5 to 2 ns per cycle in 180 nm), not numbers: Chen 33 ns and ping-pong, Guo has a CM loop, Li and Wang a 4x noisier comparator.
Days: 1 to 2 hand estimate, 3 to 5 Cadence comparator and logic, 6 window and switch, 7 answer on one page.

## Now: Cadence comparator (in this order)

Reference numbers from the TU Delft theses that reuse the Chen 2018 double-tail comparator (TSMC 180 nm, 1.8 V; S, pages are printed pages):
- Li 2024 MSc, Table 3.2 (p. 31) and 3.3 (p. 32): noise 184 / 190 µV rms (schematic / post-layout); 0.84 / 0.88 pJ per comparison; decision 367 / 431 ps at 1/10 of the noise, 276 / 310 ps at 0.78 mV; one bit cycle of the asynchronous loop 1.2 / 1.5 ns. First stage scaled down against Chen because noise shaping relaxes the noise (p. 30).
- Wang 2026 MSc, Table 3.2 and 3.3 (p. 30 to 31): noise 181 / 188 µV; 0.82 / 0.88 pJ; 359 / 425 ps and 268 / 301 ps; one bit cycle 1.4 / 1.78 ns; "only 1.5 to 2 ns is available for one-bit comparison" (p. 29).
- Not given: comparator offset before or after calibration (Li's 3.5 mV 3 sigma is the residue amplifier, not the comparator).
- Zhang 2025 MSc (28 nm, StrongARM): method only, gm/ID design flow and decision time in three parts (PDF p. 30).
- Yu 2012 PhD: no comparator data.

1. [ ] gm/ID lookup tables (generic 180 nm tables from Murmann used for now, see `Zaan_MATLAB/gmid/README.md`; PDK tables when at the office): one NMOS, one PMOS, VDS = VDD/2, sweep VGS, L = Lmin, 2 Lmin, 4 Lmin. Save ID, gm, gds, Cgg. Store in `SAR_ADC_Simulator/local-data/` (NDA).
   Check: gm/ID about 30 1/V at low current, about 10 at high current.
2. [ ] Choose StrongArm or double-tail (Chen 2018 uses double-tail, Schinkel 2007, with an extra input pair for the offset calibration). Read Razavi "The StrongARM latch" (SSC Magazine 2015) and Schinkel ISSCC 2007 first.
3. [ ] First schematic, sized from the tables.
4. [ ] Delay testbench: sweep dVin 0.1 mV to 100 mV, plot delay against ln(dVin). Slope = tau_reg. Hand estimate: 0.3 to 0.5 ns (generic values).
   Gives r = (comparator + logic delay) / tau_switch for the 7b time table.
5. [ ] Noise testbench (probability of a 1 against input, Rabuske ch. 5). Target 45 uV; 100 uV costs only 0.12 bit.
6. [ ] Offset Monte Carlo: the range Chen's calibration must cover. Left after calibration: at most 0.39 mV with w design at 3.7 tau and 0.2 LSB margin (4.2 mV was at 4.6 tau without margin).
7. [ ] Kickback onto 4.48 pF and 8.96 pF nodes, in LSB (1 LSB = 4.375 fC).

Specs from MATLAB: 1 LSB at the last node = 0.49 mV; about 1.8 to 2.1 ns per decision in total.

## Still to do: MATLAB teach-back (one step per day, next to Cadence)

Done together: 5, 6, 7a, 7b. New: 7b2 (a wait per step: 26.4 tau instead of 40.7 tau of settling).
- [ ] 7c rule met: does every chip convert right?
- [ ] 7d rule broken: do chips fail as predicted?
- [ ] 7e added versus root-sum-square
- [ ] 7f comparator offset (limit 4.2 mV with w_design)
- [ ] 7g plate parasitics (gain change, not nonlinearity)
- [ ] 7h noise sources (CDAC kT/C, comparator, jitter)
- [ ] 8 calibration and rounding (ENOB 9.26 with 12 decisions, 9.42 with 13, with memory tones)
How: read the story, do the hand check on paper, run it, tell the story back.

## Supervisor meeting (24 Nov)

- [ ] Weight design method and questions: https://claude.ai/artifact/6Gu4HmfiHjnYApi2Lp8x7b
- [ ] After the meeting: read Hotta 2010, Chang 2011 and the 2014 IEICE methodology paper in full

## Decisions

Made: alpha = 1; Guo reservoir; external V_REF; LUT calibration; Chen-style offset calibration; ENOB below 9.5 accepted;
w_design = 200 160 80 40 16 16 8 4 2 1 1 (7b, 3.7 tau, 2 % gain margin, 0.2 LSB decision margin).
Open: comparator noise target (45 uV needs about 5 times the comparator energy of 100 uV, and 100 uV costs only 0.12 bit); 12 or 13 decisions (waits for r from Cadence; break-even r about 6); new ENOB target; StrongArm or double-tail.

## Ask at the office

- [ ] Company MATLAB: is there a company licence or in-house scripts? Use that for anything with PDK data (NDA), not the school licence.
- [ ] PDK model files for Spectre: in ADE, Setup > Model Libraries shows the include path and corner section; Simulation > Netlist > Display shows the device model names. Copy those into techsweep.scs and the config.

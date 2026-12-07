# Zaan MATLAB design flow

One step at a time (scripts in `steps`, constants in `steps/zaan_constants.m`), in the order a design is decided: specification first, then the
memory cell, then the charge balance, then the comparator, and only then the CDAC.
Each step answers one question, works in charge (Q = Q+ - Q-), prints the hand
calculation next to the simulation, and hands one result to the next step.
A step is done when its check passes and I can explain every line. alpha = 1.

| Step | Question | Needs | Gives | Status |
|---|---|---|---|---|
| 0 | Specification in charge: full scale, one LSB, noise we may add | spec, start value C_M | Q_FS, Q_LSB, noise allowed | done |
| 1 | Does an ideal binary conversion end within ½ LSB of the input? | 0 | a checked model of the conversion | done |
| 2a | How small may the memory cell be for its kT/C noise? | 0 | lower limit on C_M | done: 26 fF for 25 % of the other noise |
| 2b | How large are the tones from gain mismatch between cells, and what do they cost? | 0 | tone power against C_M | done: total -65.6 dBc at 280 fF for a differential cell (two capacitors averaged; was -62.6 dBc with one capacitor per cell until 24 Nov) |
| 2c | Offset charge per cell (switch charge injection): how much spread may a cell have? | 0 | switch spec: at most 0.16 fC per cell | done; the real value needs Cadence |
| 3 | Charge balance at alpha = 1: V_REF, total CDAC charge, node growth per decision | 2 | V_REF, C_DAC | done: 0.5 V, 2.24 pF, 1 LSB = 0.98 mV at decision 1, 0.49 mV at the end |
| 4 | Noise budget so far: what is left for the comparator? | 0 to 3 | comparator noise target | done: studied sources leave 45 uV; placeholders (CDAC kT/C, extra charge, switch noise, jitter) listed apart with what is needed to check them |
| 5 | CDAC from real capacitors: mismatch, and which DNL formula is right | 3, PDK | unit 35 fF = 8 LSB, error per step | done: full range, DNL and INL ladder. DNL (input width) 0.50 LSB = 2^(B-1) A_C / sqrt(C_DAC); output jump with real weights 1.02 LSB = 2^B A_C / sqrt(C_DAC); INL about 0.5 LSB. Binary 3 sigma < 0.5 LSB needs about 23.5 pF |
| 6 | How large a mistake can redundancy repair? | 1 | the tolerance t_k, proven | done (story + hand check + simulation) |
| 7a | Which fixed errors must each decision absorb? | 5, 6 | need per decision: mismatch + offset + settling | done |
| T | How many decisions fit in the 25 ns frame? | own Cadence clock and driver delays (local), comparator from Li 2024 | N_dec, settling window | done 7 Dec (`sT_decisions_fit.m`): 12 decisions with the post-layout comparator; 13 only with the offset comparison during transmit. Numbers only in `steps/local_run.txt` |
| 7b | The weights: binary steps plus two redundant steps, every step 7.6 tau | 7a, T | w_design | done 7 Dec: binary plus the halving tail (its second 1 LSB step is redundant) plus one binary step used twice, the smallest that covers the largest need of 7a. Guo 2024 p. 2607 uses binary-scaled capacitors plus one redundant bit. No search, nothing optimised (owner 7 Dec). List in `zaan_local.m` (NDA) |
| 7b2 | A wait per step instead of one wait for all | 7a, 7b | wait per step | parked 7 Dec (owner): simple model first, one wait for all steps. Not in `run_cdac_flow` |
| 7c | Proof 1: rule met, does every chip convert right? | 7a | proof | done: every chip that meets its own rule converts right |
| 7d | Proof 2: rule broken, do chips fail where and as much as predicted? | 7a | proof | done |
| 7e | Proof 3: must the errors be added, or is root-sum-square enough? | 7a | proof | done: root-sum-square lets 19 % of chips fail |
| 7f | Comparator offset: how much may it have? | 7a | offset limit | binary done: v_os < alpha V_LSB = 0.98 mV (Rabuske eq. 4.60, simulated). For w_design the printed limit checks the tolerances only, not the range: at that limit most chips fail (7 Dec). To fix: add the range (gain margin) to the limit |
| 7g | Plate parasitics of the CDAC (Rabuske 4.5) | 7b | parasitic limits | done: no nonlinearity (< 0.1 bit) even fully unbalanced; they change the gain (range lost or codes unused), set by V_REF trim or C_TH. Real C_p from the PDK |
| 7h | The placeholder noise sources of step 4, simulated | 7b | noise per source | done: CDAC kT/C 0.19 fC, comparator 45 uV = 0.41 fC at the last node, jitter 1 ps 0.13 fC; all match their formula. Switch noise stays a placeholder (Cadence) |
| 8 | Calibration and the output word | 7 | ENOB, INL | 7 Dec: output word N_out = 12 bit for now (owner); the rounding to 10 bit (missing codes) is parked. Numbers in `steps/local_run.txt` |
| 9a | The switch of every step when every step settles 7.6 tau | 7b, T | R on max and width per step at ss, binary and w_design | done 7 Dec. Loop: C_k in series with C_PN = C_side/2 + earlier steps (C_0 = C_TH/2, as the workbench). Not yet: read switches, the earlier steps' own switches, plate parasitics |
| 9b | The redundancy left at 7.6 tau, and one shorter wait for all steps | 9a | leftover per decision, shortest common wait, R on factor | done 7 Dec. The leftover can be spent once (settling, offset or noise): owner to choose |

Run the CDAC steps in order with `run_cdac_flow` (in `steps`): 3, 5, 6, 7a, T, 7b, 9a, 9b, 7c to 7h, 8. Output goes to `steps/local_run.txt` (git ignored, NDA). After 7b, put the printed list in `zaan_local.m` as `w_design` and run again. Without `zaan_local.m` everything runs with the public stand-ins.

Rule for every step: a noise or error source enters the model only in its own step, where it is explained and checked. Until then it may appear only as a placeholder, with its assumption and what is needed to check it.

Why this order:
- Step 1 uses textbook binary steps on purpose: it checks the model, it does not choose a CDAC.
- The memory cell (2) comes first because at alpha = 1 everything follows from it:
  V_REF is fixed, C_DAC = N C_M / 2, and the node capacitance the comparator sees.
- The comparator target (4) is needed early by Cadence and only needs steps 2 and 3.
- The CDAC (5 to 7) comes after the charge it has to deliver is known.
- Settling (9) needs a real switch resistance from the PDK.

## Review 7 Dec: what is outdated (no NDA values here)

- Rerun with the foundry worst-case MOM coefficient (locally, never committed): 5, 6, 7a to 7h, 8. `A_C = 0.0103` in `zaan_constants.m` is the old stand-in.
- 7b model: the time table T = N t_comp + sum(n tau) puts settling after each decision. In the self-timed loop settling runs inside the comparator clock round; the round sets the time, settling only has to fit the window t2 + t3 + t4 - t5. The builder also minimises decisions; timing now fixes 12, so the question becomes which 12-decision list needs the smallest switches (wait per step from 7b2, switch width per step proportional to units x wait).
- Owner 7 Dec: no wait per step for now. Simple model first: every step 7.6 tau (7b, 9a), then what the leftover redundancy allows with one shorter wait for all (9b).
- 7b2: keep; read the wait as the number of tau that must fit the window, so tau per step = window / wait.
- Offset left after calibration: 0.15 mV (Malki, 7b and 7b2) against 1 mV (step 8). Our calibration is Chen / Miyahara background; one value to choose.
- 7g text: CDAC is MOM with symmetric plate parasitics (Chen p. 113), not MIM; the conclusion holds.
- Step 8 header: tone level and ENOB from before the differential cell (24 Nov); 12 decisions with a 10-bit LUT conflicts with the timing result (see WHERE_WE_ARE).
- `ENOB_aim = 9.5` and the `C_u` comment ("smallest MIM") are outdated.
- Not modelled yet: the read switches in the settling path of every step.

## Plan 7 Dec: bring the steps to the right results, one step per session

Each stage changes one thing, runs, and is checked by hand before the next. NDA values (foundry coefficients, own Cadence delays, MOM cell sizes) go only in a local, git-ignored file `steps/zaan_local.m` that `zaan_constants.m` loads when it exists.

0. Local file: `zaan_local.m` with A_C (worst case), C_u, C_M; `zaan_constants.m` loads it. Check: s0 and s3 print Q_LSB, V_REF, C_DAC and LSB per unit as expected.
1. Step 5 again: binary DNL with the worst-case MOM. Check: formula B, 512 A / sqrt(C_DAC).
2. Steps 6 and 7a again: same code, new numbers.
3. New step T: how many decisions fit in 25 ns (bit cycle t1 + t2 + t3 + t4, fixed parts, spare). Gives N.
4. Step 7b with N fixed: the 12-decision list with the least switch load; tail from LSB per unit.
5. Step 7b2: wait per step, then tau per step = window / wait, then relative switch width per step.
6. Step 7f: offset limit with the new list; choose the offset value.
7. Step 8: ENOB with 12 decisions and the LUT, against 13 decisions with the offset comparison during transmit only.
8. Later (Cadence): R_on x W of one switch at ss turns the relative widths into real widths (old step 9).

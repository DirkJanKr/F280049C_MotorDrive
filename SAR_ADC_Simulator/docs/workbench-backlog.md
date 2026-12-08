# Workbench backlog

Changes discussed in chat that are not in the workbench yet. Nothing here is built.
Add new items at the bottom with the date; strike them when done.

## Decisions to set as defaults (owner's values, U)
1. alpha = 1 (V_REF = 0.5 V) and C_M = 280 fF, from the review of 18 Nov. The workbench still starts at alpha 0.4, C_M 112 fF.
2. Reference: Guo reservoir (one CDAC), V_REF supplied externally, no MOS capacitors in the CDAC, external calibration with LUT (review 18 Nov).

## Memory cells (MATLAB steps 2a to 2c, 19 Nov)
3. Gain mismatch tones of the memory cells: total tone power sigma_eps^2 / N relative to the signal, sigma_eps = A_C / sqrt(C_M); ENOB loss log2 sqrt(1 + P_tone / P_noise). About -62.6 dBc and 0.26 bit at 280 fF. Show against C_M, with the spectrum.
4. Extra (offset) charge per cell from switch charge injection: allowed spread per cell sigma_q <= share^0.5 Q_LSB / sqrt(12) / sqrt(N (M-1)/M), 0.16 fC at 280 fF. Input for the switch design.
5. IQ band: only tones in 7 to 13 MHz remain, but the ADC noise shrinks by the same factor, so the ratio stays about the same.
6. kT/C of the memory cells: smallest C_M = 24 kT 4^B / (share N V_FS^2), 26 fF at 25 %.

## Noise
7. Switch thermal noise while the steps are connected, about sqrt(2 kT C_node) at each decision (Rabuske p. 99); at alpha 1 about 60 % of the comparator noise in charge. Missing in the budget.
8. Noise of the reservoir current and jitter of T_CHG: a random gain per sample. Missing.
9. Halving term in the precharge noise is counted twice (budget 0.1188 against 0.1176 LSB at alpha 0.4); remove it (equipartition, checked by Monte Carlo).
10. kT/C floor readout: C_DAC,min = 12 kT 4^B (1 + alpha) / (alpha^2 V_FS^2), about 0.5 pF at alpha 0.4, 0.1 pF at alpha 1.
11. Rounding with exact weights: the ½ LSB grid lines up with the 10 bit grid (ideal 10 bit); with calibrated weights it does not. Make the budget say which case it uses.

## CDAC and redundancy
12. Candidate list 216 128 72 40 24 16 8 4 2 1 ½ ½ as a preset; flag its missing overrange.
13. ENOB search: test at full scale and require a few LSB of overrange.
14. Table "what redundancy repairs and what not" on the Weights page.
15. Settling delay scheme: one delay for all steps against a short delay for the redundant steps and a long one for the binary tail; MSB switches may be smaller than proportional.

## Reference and timing
16. Guo charges 12.5 ns because his 80 MHz clock gives edges 12.5 ns apart (my reading); about 20 ns would fit with a clean edge. Make T_CHG a value on the timing page.

## Other
17. Receive focus and cells needed: the plane-wave formula underestimates with a focus (7 cells needed at 0 deg and 5 mm, 1 shown). Formula change needs approval.
18. Read-side parasitics and reset of the summing node (review feedback): C_par lowers alpha; without a reset leftover charge gives memory between samples (MATLAB step C).
19. Charge convention note on the Sources page: Q = Q+ - Q- is twice Rabuske's charge; results in LSB are equal.

## Interface with the front end (19 Nov)
20. Full scale V_FS: 1 to 2 V pp halves the relative ADC noise and offset (or allows C_M 4x smaller for the same kT/C); the cost is front-end linearity (HD3 about +12 dB for +6 dB swing), switch linearity, V_REF = 1 V at alpha 1. Joint decision with Zehou: which swing his output stage gives at HD3 below -60 dBc, and at what power.

## Contradiction found in MATLAB step 5 (20 Nov)
21. Mid-scale DNL of a binary charge-sharing CDAC: simulation and a two-step derivation give sigma = sqrt(sum of step spreads^2) ~ 2^(B-1) A_C / sqrt(C_DAC), half of the formula 2^B A_C / sqrt(C_DAC) used in cdac.js (binaryMatchingCu), the Matching page and backup slides 17, 18 and 51. The first decision needs no capacitor, so the step errors count once. Consequence: 3 sigma < 0.5 LSB needs about 23.5 pF, not 94 pF; at 18 pF 3 sigma is about 0.57 LSB, not 1.1. To verify against literature (Saberi 2011) and the workbench's own Monte Carlo before changing anything. DONE 23 Nov: cdac.js, the Mismatch page text, test and baseline changed to 2^(B-1); MATLAB step 5 is the check. Slides dropped by the owner.
   Update after the physical simulation (step 5, 20 Nov): both formulas are right for different quantities. DNL as code width on the input axis (nominal weights): 2^(B-1) A_C / sqrt(C_DAC), 0.51 LSB simulated. Jump of the output value at mid-scale with the real weights: 2^B A_C / sqrt(C_DAC), 1.04 LSB simulated. The slide claim "binary, no calibration, 3 sigma DNL < 0.5 LSB" is the first one: about 23.5 pF. Check which one the workbench Monte Carlo measured.

## Workbench review against MATLAB steps 5 to 8 (23 Nov)
22. Matching page lead still uses 2^B (formula A): (6 2^B A_C)^2 = 94 pF. Should be 2^(B-1): 23.5 pF (leads.js, matching).
23. Weights: the workbench builds weights from radix and first-step units (73 units, radix 1.9). MATLAB 7b designs them from the needs per decision (build_weights.m) with settling n_tau, gain margin and decision margin; w_design = 200 160 80 40 16 16 8 4 2 1 1 (64 units). Add w_design as default preset, and the needs-based builder.
   Update 8 Dec: MATLAB now uses `chosen_weights.m` (step 12b): the list with the largest comparator offset buffer, every step 7.6 tau, offset written as output offset s in LSB, range included. w_design and weightBuilder.js are the old 23 Nov search (3.7 tau, MIM). The workbench default should follow step 12b once Dirk-Jan has checked it (public stand-ins: 168 160 96 48 24 16 8 4 2 1 1; local list in `steps/local_run.txt`).
24. Tolerance check: the workbench passes need <= t + 0.5 LSB; MATLAB 7a and 7c prove need <= t (t = later steps + w_last - w_k) plus a decision margin. Align to MATLAB.
25. Noise budget: the read-slot gain line is 0 because "calibrated" is assumed, but read-slot calibration is an open decision; MATLAB 2b finds the memory gain tones (-62.6 dBc, 0.072 LSB^2) the largest item after quantisation. Show it by default, with calibration as an option.
26. Timing page: replace the single per-cycle budget by the 7b time table (n_tau against decisions and T / tau for r = comparator plus logic delay over tau), with inputs for comparator delay (t0, tau_reg), logic loop delay, unit switch R_on, Chen's extra offset comparison, and the sampling time.
27. New comparator page: the spec sheet from MATLAB (smallest input 0.49 mV at the last node, noise against ENOB curve, offset limit 4.2 mV and per decision, kickback limit, input common mode, time per decision) with fields for the Cadence results and pass, warn, fail checks. Include the energy estimate C_PQ = 4 kT gamma / (sigma^2 (gm/ID) V_th), E about 2 C V_DD^2.
28. Switch sizing: R_on per unit switch from the settling window, R_on <= t_settle / (2 n_tau C_u), and W from R_on W of the gm/ID table at V_DS near 0 (table in local-data).
29. Sync check: a test that compares the workbench defaults with Zaan_MATLAB/steps/zaan_constants.m (alpha, C_M, w_design, V_FS, N, bits), so they cannot drift apart again.
30. (23 Nov, owner) Keep every page that still holds for the design (IQ, Chen clock sequence, logic); remove only what is plainly wrong. Built 23 Nov: items 1, 2 (defaults), 22, 23 (w design, builder, time table), 24 (tolerance rule), 25 (slot line on), 26 (timing table, switch), 27 (comparator page), 28 (switch R on), 29 (sync test), 7 (switch noise line), 4 (extra cell charge line). Open: the read-slot line is sigma(C M) / sqrt(2 N) here but sigma(C M) / sqrt(N) in MATLAB 2b (factor 2 in power); to settle which applies to a differential cell.
31. (2 Dec) Time table for the asynchronous loop (Chen, Wang): per bit cycle t_cycle = t_dec + max(t_async, t_logic + n_k tau_k), so settling only adds time when it exceeds the window t_async - t_logic (numbers 2 + 3 + 4 - 5). The current T / tau = N_dec r + N_steps n_tau puts settling in series after every decision and overstates what redundancy saves in time. Show both views, the switch width each needs, and where redundancy still buys time through the comparator (faster, noisier early decisions; no waiting for slow decisions on small inputs).
32. (2 Dec) Built: Timing page card 'Bit cycle of the asynchronous loop' (asyncCycle in timingBudget.js: numbers 1 to 5, window 2 + 3 + 4 - 5, decisions that fit at typical and slow, unit switch R on for the window; defaults Wang post-layout, own Cadence values stay local), the older series view kept and renamed; MOM matching case (stand-in default to stay in sync with zaan_constants.m, foundry baseline and worst case derived from the MIM pair figure and the MOM density). Item 31 open: settling beyond the window is not yet added to the cycle.
33. (2 Dec, review) Built: inspector shows only what drives each page, with its effect (0 to 10 values instead of 45 to 51); rail with the current work first and beamformer, reference and IQ under "Later"; Timing page rebuilt as a learning page (one bit cycle, decisions that fit, settling worked out, what redundancy buys, the switch, prior art); Matching page leads with the foundry cases; default MOM case = foundry baseline (MATLAB sync now checks the stand-in); design search times conversions with the bit cycle; cards hidden by CSS in workbench.css (alpha sweeps, ENOB against one value, theory and ngspice checks, Rabuske formulas, on-chip LMS, the old weight search).
34. (2 Dec, review findings, open) (a) The old weight search (optimizer.js, designSearch.js) builds binary-topped lists that fail their own tolerance check at most points and counts no settling: retire it in favour of the 7b builder. (b) Neither builder counts comparator noise per decision, charge injection of the CDAC switches, halving mismatch and parasitics, or the decisions-fit limit as a constraint. (c) Done 2 Dec late: cockpit, comparator page, summary bar, Why and Redundancy pages use the bit cycle. (d) Pages not reworked yet: cockpit, budget, sar, levels, mismatch, offset, comparator, logic (add the orange and blue paths gate by gate), why (rewrite around matching), progress.
35. (2 Dec, levers page, open) (a) A button per lever that applies it (now: set the value in the side panel). (b) The clock-gate lever (−25 % on numbers 2 and 4) is an estimate: replace with Cadence E3 and E4. (c) The parasitic risk uses 500 fF as a placeholder until extraction. (d) Levers are judged one at a time; only the two cheapest per gap are combined.

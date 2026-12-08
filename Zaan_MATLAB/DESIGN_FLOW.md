# Zaan MATLAB design flow

The steps folder tells one story, from the specification to the first honest ENOB. Every step answers one question, works in charge (Q = Q+ - Q-), prints the hand calculation next to the simulation, and hands one result to the next step. A step is done when its check passes and I can explain every line. alpha = 1.

Every step file starts with the same parts: WHERE WE ARE IN THE STORY, THE QUESTION, THE STORY (cause and effect), HOW WE GOT HERE (dates and decisions), THE VALUES (with status S, D, A, U), WHAT YOU SHOULD SEE, WHAT THIS STEP GIVES TO THE NEXT STEPS. Then numbered sections that follow the story.

Run everything with `run_all_steps` in `steps` (or `run_all_steps(12)` from step 12 on). The printout goes to `steps/local_run.txt` (git ignored, NDA). Without `zaan_local.m` everything runs with the public stand-ins. All results are MATLAB estimates, not yet trusted.

Renamed 8 Dec into story order; the old name is in every header and in the table at the end. Numbers are unchanged: the new flow was run with the local values and with the public stand-ins and compared number by number with the old one. With the public stand-ins, steps 10 to 21 now use the standard list instead of the old 23 Nov list, so their public numbers differ.

8 Dec, later: step 12b added. Steps 10 to 21 now use its list (`chosen_weights.m`), and the comparator offset is written as the output offset s in LSB (`s_os` in the constants). The range check of steps 12 and 18 now counts the whole shift s.

## The story

| Step | Question | Gives | Status |
|---|---|---|---|
| **A. The specification and the input** | | | |
| 01 | Specification in charge: full scale, one LSB, noise we may add | Q_FS, Q_LSB, noise allowed | done |
| 02 | Does an ideal binary conversion end within ½ LSB of the input? | a checked model of the conversion | done |
| 03 | How small may the memory cell be for its kT/C noise? | lower limit on C_M | done: 26 fF for 25 % of the other noise |
| 04 | How large are the tones from gain mismatch between cells? | tone power against C_M | done: -65.6 dBc at 280 fF, differential cell |
| 05 | Extra charge per cell (switch charge injection): how much spread may a cell have? | switch spec: at most 0.16 fC per cell | done; the real value needs Cadence |
| **B. The CDAC: how big, how noisy** | | | |
| 06 | Charge balance at alpha = 1: V_REF, C_DAC, node growth, LSB per unit | V_REF, C_DAC | done: 0.5 V, 2.24 pF (public) |
| 07 | Noise budget so far: what is left for the comparator? | comparator noise target | done: 45 uV; placeholders listed apart |
| 08 | Binary from real capacitors: mismatch, which DNL formula is right | error per step | done: DNL formula B 2^(B-1) A_C / sqrt(C_DAC); output jump formula A |
| **C. Redundancy and the weights** | | | |
| 09 | How large a mistake can redundancy repair? | the tolerance t_k, proven | done |
| 10 | Which fixed errors must each decision absorb? | need = mismatch + offset + settling | done |
| 11 | How many decisions fit in 25 ns at ss? | N_dec, settling window | done 7 Dec: 12 (local). Section 5: your approach of 8 Dec (round fixed by the frame), information only |
| 12 | The weights: binary plus two redundant steps, every step 7.6 tau | the standard list (`standard_weights.m`), the reference for 12b | done 7 Dec: no search (owner); Guo 2024 p. 2607. 8 Dec: range check counts the whole offset s |
| 12b | The weights for the errors we do not know yet: which list copes with the largest comparator offset? | the chosen list (`chosen_weights.m`) | done 8 Dec: owner chose the search list; offset as output offset s, Chen 2018 p. 123 |
| 13 | Proof 1: rule met, does every chip convert right? | proof | done |
| 14 | Proof 2: rule broken, do chips fail as predicted? | proof | done |
| 15 | Proof 3: must the errors be added? | proof | done: root-sum-square lets chips fail |
| **D. The circuit behind the weights** | | | |
| 16 | The switch of every step at 7.6 tau | R on max and width per step | done; not yet: read switches, earlier switches, parasitics, body effect (8 Dec note) |
| 17 | The redundancy left, and one shorter wait for all | leftover, shortest common wait | done; spending it is the owner's choice |
| 18 | Comparator offset: how much may it have? | offset limit | done: binary 0.98 mV (Rabuske eq. 4.60); for both lists the limit includes the range (8 Dec) |
| 19 | Plate parasitics (Rabuske 4.5) | parasitic limits | done: gain, not linearity. V_CM 0.6 V here against 0.9 V in the switch note: flag |
| **E. Everything together** | | | |
| 20 | The noise sources of step 07, simulated | noise per source | done: every source within 10 % of its formula |
| 21 | Calibration, the second rounding, ENOB | ENOB, INL | done with N_out = 12 (owner 7 Dec); 10 bit parked; conflicts with the 10-bit output rule |

Parked (not in `run_all_steps`): `parked/p1_wait_per_step.m` (a wait per step, 23 Nov; owner 7 Dec: simple model first) and `parked/p2_weights_by_search.m` (the 23 Nov search that made the old list 200 160 80 40 16 16 8 4 2 1 1; with today's assumptions it gives a different list). Side files: `comparator/c1_double_tail_timing.m` (hand model of 1 Dec, replaced by Li 2024 in step 11), `gmid/` (gm/ID tables).

## Helpers (one job each, explained in their header)

| File | Job |
|---|---|
| `zaan_constants.m` | every value with its status; loads `zaan_local.m` (NDA) when it exists |
| `ideal_setup.m`, `one_conversion.m` | one conversion; errors are switched on one at a time in the setup |
| `halving_tail.m` | the steps below one unit capacitor (charge halving) |
| `tolerance_per_decision.m` | t_k = later steps + last step - own step |
| `design_values.m` | the values the weight helpers need, in one struct |
| `errors_per_decision.m` | tolerance, mismatch, offset, settling and need per decision; reach and the reach needed |
| `list_carries.m` | does a list cope with an output offset (every decision, the last decisions, the range)? |
| `largest_output_offset.m` | the largest output offset a list copes with, and what limits it |
| `standard_weights.m` | the standard list of step 12 (steps 12b, 16 and 18 compare with it) |
| `chosen_weights.m` | the list of step 12b, by search; every later step calls it |
| `random_chips_on_a_ramp.m` | Monte Carlo: many chips convert a slow ramp, read with their own weights |
| `convert_with_errors.m`, `read_with_lut.m` | step 21: a conversion with all errors on, and the read through the LUT |

Rule for every step: a noise or error source enters the model only in its own step, where it is explained and checked. Until then it may appear only as a placeholder, with its assumption and what is needed to check it.

## Old name to new name

| Old | New | Old | New |
|---|---|---|---|
| s0_charge_scale | s01_specification_in_charge | s7b_design_weights | s12_weights |
| s1_ideal_conversion | s02_one_ideal_conversion | s7c_rule_met | s13_proof_rule_met |
| s2a_memory_ktc | s03_memory_cell_ktc_noise | s7d_rule_broken | s14_proof_rule_broken |
| s2b_memory_mismatch_tones | s04_memory_cell_gain_tones | s7e_linear_vs_rss | s15_proof_errors_add_up |
| s2c_memory_offset_tones | s05_memory_cell_extra_charge | s9a_switch_full_settling | s16_switch_per_step |
| s3_charge_balance | s06_charge_balance | s9b_redundancy_left | s17_redundancy_left |
| s4_noise_budget | s07_noise_budget | s7f_offset | s18_comparator_offset |
| s5_cdac_mismatch | s08_binary_cdac_mismatch | s7g_parasitics | s19_plate_parasitics |
| s6_tolerance_rule | s09_redundancy_tolerance | s7h_noise_sources | s20_noise_sources |
| s7a_errors_per_decision | s10_errors_per_decision | s8_calibration | s21_calibration_and_enob |
| sT_decisions_fit | s11_decisions_that_fit | s7b2_wait_per_step | parked/p1_wait_per_step |
| run_cdac_flow | run_all_steps | build_weights | parked/p2_weights_by_search |
| cs_sar | one_conversion (+ ideal_setup) | fixed_errors | errors_per_decision |
| chip_errors | random_chips_on_a_ramp | | |

The old helpers (`cs_sar.m`, `fixed_errors.m`, `chip_errors.m`, `step_waits.m`, `build_weights.m`) live on in `parked/`, only for the two parked files.

## Still open in the model (no NDA values here)

- The workbench default list is still the old 200 160 80 40 16 16 8 4 2 1 1 (backlog).
- s_os = 2 LSB is an assumption (twice Chen's calibrated value); the real value comes from the comparator and its calibration.
- The search of step 12b is greedy: reliable at 7.6 tau, not proven to give the best list.
- Steps 16 and 19: V_CM 0.6 V against a node near 0.9 V; body effect on the switches (8 Dec).
- Steps 10, 20, 21: comparator noise 50 uV (graph only) against 45 uV.
- Step 21: N_out 12 against the 10-bit output rule; 12 or 13 decisions.
- `T = 300 K` against the 85 °C timing corner; `ENOB_aim = 9.5` is outdated.
- Not modelled yet: the read switches in the settling path of every step; switch noise.

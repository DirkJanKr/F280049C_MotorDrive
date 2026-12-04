# Accuracy register: architecture review, 11 Dec 2026

Every claim on the slides of the review deck, with its status on 4 Dec. The deck itself is local (`Architecture_Review_Zaan_11-12.pptx`, not in the repo: it shows foundry matching numbers). NDA values and own Cadence numbers are not repeated here. Each slide also carries these lines in its speaker notes. When a claim is checked, change its tag here and in the notes.

| Tag | Meaning | Count |
|---|---|---|
| S✓ | checked in the source today, page given | 20 |
| S | source as cited in the 18 Nov deck, not rechecked today | 16 |
| D✓ | derived, recomputed today | 27 |
| D | derived earlier (MATLAB, workbench, hand budget), not recomputed today | 14 |
| E | workbench estimate, not yet trusted | 3 |
| A | assumption | 6 |
| U | owner decision or specification | 18 |
| ? | not verified, open | 7 |
| ✗→ | wrong or outdated in the 18 Nov deck, corrected in this deck | 3 |

| Slide | Title | Tag | Claim | Source |
|---|---|---|---|---|
| 3 | Three questions for you today | U | Calibration decided external with a LUT | owner, 18 Nov |
| 3 | Three questions for you today | S✓ | Wang 2026: external sine not viable in an integrated ultrasound ASIC; on-chip calibration | Wang 2026 MSc thesis p. 11 |
| 3 | Three questions for you today | S✓ | On-chip calibration costs +28 % ADC core area in Wang's design | Wang 2026 MSc thesis p. 50 |
| 3 | Three questions for you today | D | Raw decisions off chip: ENOB 9.67 against 9.32 | 26 Nov hand budget, not recomputed |
| 5 | Top-level architecture | D✓ | 16 tiles × 16 = 256 elements; 256 × 200 µm = 51.2 mm | recomputed |
| 5 | Top-level architecture | U | f0 10 MHz, band 7 to 13 MHz, fs 40 MS/s, 10-bit output, ±15° per tile | owner specification |
| 5 | Top-level architecture | ? | Wrist, image depth 30 mm; 3-terminal PMUT with split top electrode; two HV pulsers | system team, not checked by me |
| 6 | Initial values the ADC is based on | D✓ | 1 / 40 MS/s = 25 ns; 2^10 = 1024 levels; 1 V pp differential = ±0.25 V per side | recomputed |
| 6 | Initial values the ADC is based on | U | ENOB below 9.5 accepted, new target not set | owner |
| 6 | Initial values the ADC is based on | U | 40 MS/s, 10 bit, 1 V pp, 7 to 13 MHz | owner specification from Zehou's front end |
| 6 | Initial values the ADC is based on | ✗→ | ENOB about 9.5 and SNDR 59.0 dB removed | 18 Nov deck slide 4 |
| 7 | Prior art: Chen 2018 | S | Delay and sum with memory cells p. 3053; merged beamformer p. 3061; self-timed logic p. 3057; offset calibration p. 3058 | Chen 2018 JSSC, pages from the 18 Nov deck |
| 7 | Prior art: Chen 2018 | S✓ | Self-timed SAR logic, comparator outputs read at the chip edge | Chen 2018 PhD thesis p. 107 |
| 7 | Prior art: Chen 2018 | S✓ | Background offset calibration measured: about 120 cycles, 6 LSB to -1 LSB | Chen 2018 PhD thesis p. 123 |
| 7 | Prior art: Chen 2018 | ✗→ | Page range removed from the reference: 2872 to 2883 conflicts with the cited pages 3053 to 3061 (probably 3050 to 3064, to check) | 18 Nov deck slide 5 |
| 8 | What Zaan changes | S✓ | Chen: 30 MHz beamforming clock | Chen 2018 PhD thesis p. 109 |
| 8 | What Zaan changes | S✓ | Chen: 9-channel subarray | Chen 2018 PhD thesis p. 102 |
| 8 | What Zaan changes | S✓ | Chen: 8 memory cells per channel (M = 8) | Chen 2018 PhD thesis p. 110 |
| 8 | What Zaan changes | D✓ | Chen α = 9 × 133 fF / (2 × 1.5 pF) = 0.40 | values from the 18 Nov deck (Chen pp. 3055 to 3056) |
| 8 | What Zaan changes | S | Chen: two CDACs in ping-pong; binary weights without weight calibration | Chen 2018 JSSC p. 3056, from the 18 Nov deck |
| 8 | What Zaan changes | U | Zaan: 40 MS/s, 16 channels, α = 1, reservoir, redundancy with calibration | owner |
| 8 | What Zaan changes | D✓ | Zaan: 22 cells | slide on the delay range |
| 9 | What the beamformer does | U | Delay step 12.5 ns; 22 memory cells per channel | owner, 18 Nov deck |
| 10 | Delay range sets 22 cells per channel | D✓ | D = 3.0 mm; d = 0.776 mm; τmax = 504.2 ns; K = 21; M = 22; 704 capacitors | recomputed |
| 10 | Delay range sets 22 cells per channel | A | c = 1540 m/s; pitch 200 µm | tissue value; system specification |
| 11 | Delay step: 25 ns is too coarse | D✓ | Neighbour delay at 15°: 200 µm × sin 15° / 1540 m/s = 33.6 ns | recomputed |
| 11 | Delay step: 25 ns is too coarse | D✓ | Worst sidelobe, 0.5 to 15° steering, 16 elements, 10 MHz: exact -13.1 dB, 25 ns -6.6 dB, 12.5 ns -9.5 dB, 6.25 ns -11.2 dB (to the ideal peak) | array factor recomputed |
| 11 | Delay step: 25 ns is too coarse | S | 12.5 ns at 40 MS/s with an 80 MHz delay clock | Guo PhD 2023 p. 56, from the 18 Nov deck |
| 13 | Charge sharing: precharge, then connect | S | First charge-sharing SAR, Fig. 13.5.1 | Craninckx and Van der Plas, ISSCC 2007 (18 Nov deck) |
| 14 | Why we stay in the charge domain | S | The precharge charge is the same every sample | Chen 2018 p. 3056, Guo 2024 p. 2609 (18 Nov deck) |
| 15 | Price 1: the CDAC sets the memory cells | D✓ | Charge balance: 16 × 1 V × 280 fF = 4 × 0.5 V × 2.24 pF = 4.48 pC | recomputed |
| 15 | Price 1: the CDAC sets the memory cells | A | C M 280 fF is a start value | owner |
| 15 | Price 1: the CDAC sets the memory cells | S | Factor 4 in the charge balance | Malki 2014 §V-C, from the 18 Nov deck |
| 16 | Price 2: the comparator sees less | D | Chen (α = 0.4): 100, 44, 35, 31, 29 % | Rabuske 2016 eq. 5 p. 1412, from the 18 Nov deck, not rechecked |
| 16 | Price 2: the comparator sees less | D✓ | Zaan (α = 1): α / (1 + α) = 50 % left at the last decision | recomputed |
| 17 | One ratio sets the penalty: α | S | α = N·C M / (2·C DAC); attenuation V = Q / (C TH / 2 + C DAC) | Rabuske 2016 eqs. 3 and 5, from the 18 Nov deck |
| 17 | One ratio sets the penalty: α | D✓ | Errors weigh (1 + α) / α: 3.5 at α 0.4, 2.0 at α 1; 29 % and 50 % left | recomputed |
| 17 | One ratio sets the penalty: α | U | α = 1, V REF 0.5 V | owner, 18 Nov |
| 18 | Reference: one CDAC with a reservoir | S | Ping-pong reference p. 3056; reservoir reference p. 2609 | Chen 2018 and Guo 2024, from the 18 Nov deck |
| 18 | Reference: one CDAC with a reservoir | U | One CDAC with a reservoir; V REF external | owner, 18 Nov |
| 20 | Binary fails with every silicon value | S | MOM mismatch model predictive, not silicon based; baseline and worst case advised; MIM model silicon based | foundry reply via the analog team, 2 Dec (values local, NDA) |
| 20 | Binary fails with every silicon value | D✓ | Pair σ at 280 fF per case: MIM from the foundry coefficient and the unit area; MOM from the own Monte Carlo scaled by the coefficient ratio (values in the deck) | recomputed |
| 20 | Binary fails with every silicon value | D✓ | MOM better (baseline) to worse (worst case) than MIM at the same capacitance (ratios in the deck) | recomputed |
| 20 | Binary fails with every silicon value | D | Own Monte Carlo at 280 fF (MOM and MIM); MIM to rerun | own PDK Monte Carlo, 25 Nov |
| 20 | Binary fails with every silicon value | D✓ | Binary 10-bit limit 0.13 % pair σ (3σ DNL ≤ 0.5 LSB, C DAC 2.24 pF) | recomputed |
| 20 | Binary fails with every silicon value | E | The redundant weights still leave room at every decision | workbench, 2 Dec |
| 20 | Binary fails with every silicon value | U | Redundancy and calibration stay; memory capacitors MIM | owner, 2 Dec |
| 20 | Binary fails with every silicon value | ? | MOM density and unit size | owner to confirm |
| 21 | The problem: binary cannot repair mismatch | D | Illustrative 5-bit example | own, 18 Nov deck |
| 21 | The problem: binary cannot repair mismatch | S | Sub-radix-2 search with calibration | Kuttner 2002; Liu, Huang, Chiu 2011 (18 Nov deck, not rechecked) |
| 22 | Redundancy: the input stays in reach | D | Illustrative 5-bit example | own, 18 Nov deck |
| 22 | Redundancy: the input stays in reach | S | Sub-radix-2 search with calibration | Kuttner 2002; Liu, Huang, Chiu 2011 (18 Nov deck, not rechecked) |
| 23 | Calibration: the right code | D | Illustrative 5-bit example | own, 18 Nov deck |
| 23 | Calibration: the right code | S | Sub-radix-2 search with calibration | Kuttner 2002; Liu, Huang, Chiu 2011 (18 Nov deck, not rechecked) |
| 24 | Calibration: external signal, fit, LUT | U | External calibration with a LUT | owner, 18 Nov |
| 24 | Calibration: external signal, fit, LUT | ? | Number of raw decisions: 12 or 13 | open (MATLAB step 8) |
| 24 | Calibration: external signal, fit, LUT | S | Least-squares weight fit with a known sine | JSTS 2019; Li, Wang, Temes 2012 (18 Nov deck) |
| 24 | Calibration: external signal, fit, LUT | S✓ | Wang 2026 calls calibration with an injected sine not viable in an integrated ultrasound ASIC | Wang 2026 MSc thesis p. 11 |
| 25 | Cell mismatch puts tones in the band | S✓ | Memory-cell mismatch repeats with period M / fS; Chen subtracted a recorded pattern off chip | Chen 2018 PhD thesis pp. 110 to 111 |
| 25 | Cell mismatch puts tones in the band | S✓ | Tones at fS / 8 and harmonics measured before that correction | Chen 2018 PhD thesis p. 122 |
| 25 | Cell mismatch puts tones in the band | D✓ | Zaan: k × 40 MHz / 22 = k × 1.82 MHz; in 7 to 13 MHz: 7.27, 9.09, 10.91, 12.73 MHz | recomputed |
| 25 | Cell mismatch puts tones in the band | E | Tone level with MIM memory cells | workbench tones page, not yet trusted |
| 25 | Cell mismatch puts tones in the band | ? | Mismatch scrambling | Chen 2018 PhD thesis section 4.3.3, not read today |
| 25 | Cell mismatch puts tones in the band | U | Read-slot gain calibration | open |
| 27 | One bit: the clock loop and the charge race | D✓ | Bit cycle = t1 + max(t2 + t3 + t4, t5 + k·τ); window = t2 + t3 + t4 - t5 | derived 3 Dec, rechecked 4 Dec |
| 27 | One bit: the clock loop and the charge race | D✓ | k = ln 2048 = 7.62 for half an LSB after a full-scale step | recomputed |
| 27 | One bit: the clock loop and the charge race | S✓ | Self-timed loop as in Chen | Chen 2018 PhD thesis p. 107 |
| 27 | One bit: the clock loop and the charge race | ? | τ of the CDAC switch | not sized yet |
| 28 | 13 fit on schematic, 12 after layout | S✓ | Li 2024 comparator: t1 276 ps at LSB/2 and 367 ps at σ/10, reset 80.5 ps (schematic); 310, 431, 137 ps post-layout | Li 2024 MSc thesis Tables 3.2 and 3.3, pp. 31 to 32 |
| 28 | 13 fit on schematic, 12 after layout | D | Own clock path and logic delays at ss | own Cadence runs (local, not shown) |
| 28 | 13 fit on schematic, 12 after layout | A | Li's times × 1.44 to ss; layout slowdown with Li's ratios; read slot 0.57 ns at tt; 3 hard looks | assumptions |
| 28 | 13 fit on schematic, 12 after layout | D✓ | 12, 13 and 14 decisions fit on schematic; after layout 12 fits, 13 and 14 do not | recomputed 4 Dec |
| 28 | 13 fit on schematic, 12 after layout | D✓ | Each case that fits leaves room to settle fully; the τ limit per case is computed, not shown | recomputed 4 Dec |
| 28 | 13 fit on schematic, 12 after layout | ? | Spare time at ss for a slow decision, or a timeout | owner to decide |
| 29 | More decisions do not make the loop faster | D✓ | Binary 11 looks at full settling against 13 redundant looks at 3.7 τ: the redundant conversion is not shorter (percentages in the deck) | recomputed 4 Dec at tt, τ = 40 ps (A) |
| 29 | More decisions do not make the loop faster | E | 3.7 τ per step with the redundant weights | workbench, MATLAB step 7b |
| 29 | More decisions do not make the loop faster | ✗→ | "More decisions, yet not slower" assumed settling after each decision; in the self-timed loop settling overlaps the clock path | 18 Nov deck slide 24 |
| 30 | Comparator noise costs energy | S✓ | Li 2024: 184 µV rms noise, 0.84 pJ per comparison (schematic) | Li 2024 MSc thesis Table 3.2 p. 31 |
| 30 | Comparator noise costs energy | D✓ | Energy ∝ 1 / σ² at equal speed: 2.8 pJ at 100 µV, 11.4 pJ at 50 µV; × 14 × 40 MS/s = 1.6 and 6.4 mW | recomputed, first order |
| 30 | Comparator noise costs energy | A | Same topology and speed as Li | assumption |
| 30 | Comparator noise costs energy | U | Noise target open (45 to 100 µV); offset by background calibration | owner, 23 Nov |
| 32 | Output: raw decisions off-chip | D | ENOB 9.32 (on-chip LUT, 10 bit) against 9.67 (raw decisions) | 26 Nov hand budget at 280 fF, not recomputed |
| 32 | Output: raw decisions off-chip | D✓ | Data per tile: 10 × 40 MS/s = 400 Mb/s; 12 or 13 × 40 MS/s = 480 to 520 Mb/s | recomputed |
| 32 | Output: raw decisions off-chip | ? | What the back end and the IQ demodulator take | question 2 |
| 33 | Each measurement point proves a claim | S✓ | Chen: test signals on transducer pads, so the AFE set the noise floor (SNDR 51.8 dB) | Chen 2018 PhD thesis pp. 121, 123 |
| 33 | Each measurement point proves a claim | S✓ | Chen: comparator outputs to the chip edge; 1.5 Gb/s LVDS link to an FPGA; link tested with an on-chip PRBS generator | Chen 2018 PhD thesis pp. 107 to 109, 121, 123 |
| 33 | Each measurement point proves a claim | S✓ | Chen: memory-cell ripple recorded with grounded inputs and subtracted; offset calibration convergence shown | Chen 2018 PhD thesis pp. 110 to 111, 122 to 123 |
| 33 | Each measurement point proves a claim | S✓ | Tan: test input with enable at the AFE input, test output after the TGC, slow parallel outputs | Tan 2016 MSc thesis p. 55 |
| 33 | Each measurement point proves a claim | S✓ | Wang: three separate supplies; FPGA over GPIO with mode pins and calibration flags | Wang 2026 MSc thesis pp. 51, 57 |
| 33 | Each measurement point proves a claim | D | The eight points and their costs are a proposal, not designed | own, 4 Dec |
| 33 | Each measurement point proves a claim | D✓ | Raw decisions at full rate: 13 to 14 bits × 40 MS/s = 520 to 560 Mb/s per tile | recomputed |
| 34 | Zaan in one picture: blocks and power | S✓ | Chen: beamforming ADC 1.58 mW per subarray | Chen 2018 PhD thesis p. 120 |
| 34 | Zaan in one picture: blocks and power | D✓ | 1.58 mW × 40/30 × 14/11 = 2.68 mW | recomputed |
| 34 | Zaan in one picture: blocks and power | D✓ | Reference: 1.8 V × 2.24 pF × 0.5 V × 40 MS/s = 0.08 mW | recomputed |
| 34 | Zaan in one picture: blocks and power | D✓ | Total 4.4 to 9.1 mW per tile, 0.27 to 0.57 mW per element | recomputed |
| 34 | Zaan in one picture: blocks and power | A | Comparator counted on top of Chen's ADC power (Chen's own comparator counted twice: conservative) | assumption |
| 35 | Goal of the thesis and planning | U | Tape-out 31 March 2027 | owner |
| 35 | Goal of the thesis and planning | U | Design review end of January; thesis defence end of June | 25 Nov plan |
| 35 | Goal of the thesis and planning | A | Chip back mid August to September | 25 Nov plan |
| 36 | Decided and open | U | Decisions with dates | CLAUDE.md and WHERE_WE_ARE.md |
| 36 | Decided and open | U | Open list | WHERE_WE_ARE.md, 3 Dec |
| 39 | Receive steering: ±15° per tile | D | MATLAB study of two neighbouring apertures | own, 18 Nov deck |
| 39 | Receive steering: ±15° per tile | U | ±15° per tile, approved by Yahua | 18 Nov deck |
| 40 | Tolerance: how big an error may be | D | Tolerance t i = sum of later weights + 1 - w i | own derivation, 29 Oct |
| 41 | A wrong decision is repaired too | D | Illustrative 5-bit example | own, 18 Nov deck |
| 42 | Charge halving: steps below one unit | S | Charge halving: Craninckx 2007 Fig. 13.5.3; Malki 2014 Fig. 10 p. 1180 | from the 18 Nov deck |
| 43 | Offset can be trimmed, Chen 2018 | S | Background offset calibration p. 3058, Fig. 18 p. 3060 | Chen 2018 JSSC, from the 18 Nov deck |
| 43 | Offset can be trimmed, Chen 2018 | S✓ | Convergence about 120 cycles, 6 LSB to -1 LSB | Chen 2018 PhD thesis p. 123 |
| 43 | Offset can be trimmed, Chen 2018 | U | Offset by background calibration | owner, 23 Nov |
| 44 | Backup: 12.5 ns steps with 25 ns cells | D | Cell count with 12.5 ns steps stays 22 | own, 18 Nov deck |
| 44 | Backup: 12.5 ns steps with 25 ns cells | S | Subarray beamformer paper, Fig. 4 | from the 18 Nov deck |
| 45 | Backup: delay quantisation | D✓ | Worst sidelobe recomputed: exact -13.1, 25 ns -6.6, 12.5 ns -9.5, 6.25 ns -11.2 dB (to the ideal peak) | array factor, 4 Dec |
| 46 | Calibration adds a second rounding | D | Second quantisation: rounding the calibrated sum to 10 bits | MATLAB and workbench, 25 Nov, not recomputed |
| 47 | Charge balance links CM, VREF and CDAC | D✓ | Charge balance with Zaan values: 4.48 pC on both sides | recomputed |

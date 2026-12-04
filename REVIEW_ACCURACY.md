# Accuracy register: architecture review, 11 Dec 2026

Every claim on the slides of the review deck, with its status on 4 Dec. The deck itself is local (`Architecture_Review_Zaan_11-12.pptx`, not in the repo: it shows foundry matching numbers). NDA values and own Cadence numbers are not repeated here. Each slide also carries these lines in its speaker notes. When a claim is checked, change its tag here and in the notes.

| Tag | Meaning | Count |
|---|---|---|
| S✓ | checked in the source today, page given | 19 |
| S | source as cited in the 18 Nov deck, not rechecked today | 20 |
| D✓ | derived, recomputed today | 40 |
| D | derived earlier (MATLAB, workbench, hand budget), not recomputed today | 15 |
| E | workbench estimate, not yet trusted | 3 |
| A | assumption | 9 |
| U | owner decision or specification | 19 |
| ? | not verified, open | 5 |
| ✗→ | wrong or outdated in the 18 Nov deck, corrected in this deck | 9 |

| Slide | Title | Tag | Claim | Source |
|---|---|---|---|---|
| 4 | Top-level architecture | D✓ | 16 tiles × 16 = 256 elements; 256 × 200 µm = 51.2 mm | recomputed |
| 4 | Top-level architecture | U | f0 10 MHz, band 7 to 13 MHz, fs 40 MS/s, 10-bit output, ±15° per tile | owner specification |
| 4 | Top-level architecture | ? | Wrist, image depth 30 mm; 3-terminal PMUT with split top electrode; two HV pulsers | system team, not checked by me |
| 5 | Initial values the ADC is based on | D✓ | 1 / 40 MS/s = 25 ns; 2^10 = 1024 levels; 1 V pp differential = ±0.25 V per side | recomputed |
| 5 | Initial values the ADC is based on | U | ENOB below 9.5 accepted, new target not set | owner |
| 5 | Initial values the ADC is based on | U | 40 MS/s, 10 bit, 1 V pp, 7 to 13 MHz | owner specification from Zehou's front end |
| 5 | Initial values the ADC is based on | ✗→ | ENOB about 9.5 and SNDR 59.0 dB removed | 18 Nov deck slide 4 |
| 6 | Prior art: Chen 2018 | S | Delay and sum with memory cells p. 3053; merged beamformer p. 3061; self-timed logic p. 3057; offset calibration p. 3058 | Chen 2018 JSSC, pages from the 18 Nov deck |
| 6 | Prior art: Chen 2018 | S✓ | Self-timed SAR logic, comparator outputs read at the chip edge | Chen 2018 PhD thesis p. 107 |
| 6 | Prior art: Chen 2018 | S✓ | Background offset calibration measured: about 120 cycles, 6 LSB to -1 LSB | Chen 2018 PhD thesis p. 123 |
| 6 | Prior art: Chen 2018 | ✗→ | Page range removed from the reference: 2872 to 2883 conflicts with the cited pages 3053 to 3061 (probably 3050 to 3064, to check) | 18 Nov deck slide 5 |
| 7 | What Zaan changes | S✓ | Chen: 30 MHz beamforming clock | Chen 2018 PhD thesis p. 109 |
| 7 | What Zaan changes | S✓ | Chen: 9-channel subarray | Chen 2018 PhD thesis p. 102 |
| 7 | What Zaan changes | S✓ | Chen: 8 memory cells per channel (M = 8) | Chen 2018 PhD thesis p. 110 |
| 7 | What Zaan changes | D✓ | Chen α = 9 × 133 fF / (2 × 1.5 pF) = 0.40 | values from the 18 Nov deck (Chen pp. 3055 to 3056) |
| 7 | What Zaan changes | S | Chen: two CDACs in ping-pong; binary weights without weight calibration | Chen 2018 JSSC p. 3056, from the 18 Nov deck |
| 7 | What Zaan changes | U | Zaan: 40 MS/s, 16 channels, α = 1, reservoir, redundancy with calibration | owner |
| 7 | What Zaan changes | D✓ | Zaan: 22 cells | slide on the delay range |
| 8 | What the beamformer does | U | Delay step 12.5 ns; 22 memory cells per channel | owner, 18 Nov deck |
| 9 | Delay range sets 22 cells per channel | D✓ | D = 3.0 mm; d = 0.776 mm; τmax = 504.2 ns; K = 21; M = 22; 704 capacitors | recomputed |
| 9 | Delay range sets 22 cells per channel | A | c = 1540 m/s; pitch 200 µm | tissue value; system specification |
| 10 | Delay step: 25 ns is too coarse | D✓ | Neighbour delay at 15°: 200 µm × sin 15° / 1540 m/s = 33.6 ns | recomputed |
| 10 | Delay step: 25 ns is too coarse | D✓ | Worst sidelobe, 0.5 to 15° steering, 16 elements, 10 MHz: exact -13.1 dB, 25 ns -6.6 dB, 12.5 ns -9.5 dB, 6.25 ns -11.2 dB (to the ideal peak) | array factor recomputed |
| 10 | Delay step: 25 ns is too coarse | S | 12.5 ns at 40 MS/s with an 80 MHz delay clock | Guo PhD 2023 p. 56, from the 18 Nov deck |
| 12 | Charge sharing: precharge, then connect | S | First charge-sharing SAR, Fig. 13.5.1 | Craninckx and Van der Plas, ISSCC 2007 (18 Nov deck) |
| 13 | Why we stay in the charge domain | S | The precharge charge is the same every sample | Chen 2018 p. 3056, Guo 2024 p. 2609 (18 Nov deck) |
| 14 | Reference: one CDAC with a reservoir | S | Ping-pong reference p. 3056; reservoir reference p. 2609 | Chen 2018 and Guo 2024, from the 18 Nov deck |
| 14 | Reference: one CDAC with a reservoir | U | One CDAC with a reservoir; V REF external | owner, 18 Nov |
| 15 | Charge balance links CM, VREF and CDAC | D✓ | With Zaan values: 16 × 1 V × 280 fF = 4 × 0.5 V × 2.24 pF = 4.48 pC | recomputed |
| 15 | Charge balance links CM, VREF and CDAC | S | Factor 4 = 2 (single-ended to differential) × 2 (parallel or antiparallel) | Malki 2014 §V-C, from the 18 Nov deck |
| 16 | Price 1: the CDAC sets the memory cells | D✓ | C M = 4·V REF·C DAC / (N·V in,max) = 4 × 0.5 V × 2.24 pF / (16 × 1 V) = 280 fF; 704 × 280 fF = 197 pF = 88 × C DAC | recomputed |
| 16 | Price 1: the CDAC sets the memory cells | D✓ | 704 = 22 cells × 16 channels × 2 sides | recomputed |
| 16 | Price 1: the CDAC sets the memory cells | A | C M 280 fF is a start value | owner |
| 17 | Price 2: the comparator sees less | D | Chen (α = 0.4): 100, 44, 35, 31, 29 %; errors × 3.5 at the last decision | Rabuske 2016 eq. 5 p. 1412, from the 18 Nov deck, not rechecked |
| 18 | One ratio sets the penalty: α | S | α = N·C M / (2·C DAC); attenuation V = Q / (C TH / 2 + C DAC) | Rabuske 2016 eqs. 3 and 5, from the 18 Nov deck |
| 18 | One ratio sets the penalty: α | D✓ | Errors weigh (1 + α) / α: 3.5 at α 0.4, 2.0 at α 1; 29 % and 50 % left | recomputed |
| 20 | CDAC in MOM, memory cells in MIM | S✓ | Chen 2018: MOM unit capacitors with symmetric plate parasitic capacitance, to minimise the differential capacitance mismatch; 23 fF units, 67 per DAC, about 1.5 pF | Chen 2018 PhD thesis pp. 113 to 114 |
| 20 | CDAC in MOM, memory cells in MIM | U | CDAC in MOM, memory cells in MIM | owner, 27 Nov |
| 20 | CDAC in MOM, memory cells in MIM | U | MIM for the memory cells because routing 704 capacitors is easier: the MIM sits above the lower metals, wiring runs underneath | owner reason; routing under the MIM not checked against the design rules |
| 20 | CDAC in MOM, memory cells in MIM | A | Cross-sections are sketches, not to scale | own |
| 21 | Conventional sizing: a huge CDAC array | D✓ | Binary C DAC for 3σ DNL ≤ 0.5 LSB = (6 × 512 × A single)^2, per matching case (values in the deck) | recomputed; formula as MATLAB step 5 |
| 21 | Conventional sizing: a huge CDAC array | D✓ | Memory cell at V REF 200 mV (α 0.4) = C DAC / 20; 704 cells; ratios to Chen (values in the deck) | recomputed |
| 21 | Conventional sizing: a huge CDAC array | S | Chen: 23 fF MOM units, about 1.5 pF CDAC; 133 fF memory cells, 144 memory capacitors = 19.2 pF | Chen 2018 PhD thesis p. 113; 18 Nov deck (133 fF) |
| 21 | Conventional sizing: a huge CDAC array | S | MOM: baseline and worst-case coefficients advised, model not silicon based | foundry reply, 2 Dec (values local, NDA) |
| 21 | Conventional sizing: a huge CDAC array | ✗→ | 94 pF, 4.7 pF, 3.3 nF came from (6 × 1024 × A)^2: for a bipolar CDAC the size is four times smaller | 18 Nov deck slide 17 |
| 22 | What if we go smaller? | D✓ | 3σ DNL at 17.9 pF (512 × 35 fF), MOM worst case: above 0.5 LSB (value in the deck) | own simulation 4 Dec |
| 22 | What if we go smaller? | A | 35 fF unit capacitor | kept from MATLAB step 5 |
| 22 | What if we go smaller? | ✗→ | 1.1 LSB at 18 pF (formula with 1024) | 18 Nov deck slide 18 |
| 23 | Smaller CDAC: binary fails the DNL rule | D✓ | 3σ DNL at 17.9 and 2.24 pF per matching case: at 2.24 pF only the MOM model passes (values in the deck) | own Monte Carlo 4 Dec, 1500 chips per case |
| 23 | Smaller CDAC: binary fails the DNL rule | D✓ | Chips over 0.5 LSB and chips with a missing code at 2.24 pF, per matching case (values in the deck) | own Monte Carlo 4 Dec |
| 23 | Smaller CDAC: binary fails the DNL rule | D✓ | Formula B agrees with the simulation; the worst case is lower in simulation because a code cannot be narrower than zero | recomputed |
| 23 | Smaller CDAC: binary fails the DNL rule | S | Pair σ at 280 fF: foundry coefficients (MOM) and PDK (MIM) | foundry reply 2 Dec (NDA); own Monte Carlo 25 Nov |
| 23 | Smaller CDAC: binary fails the DNL rule | A | Structure as MATLAB step 5: whole units of 35 fF, charge halving for the last 3 bits; 16 bits of the typical chip shown | kept from step 5 |
| 24 | The problem: binary cannot repair mismatch | D | Illustrative 5-bit example | own, 18 Nov deck |
| 24 | The problem: binary cannot repair mismatch | S | Sub-radix-2 search with calibration | Kuttner 2002; Liu, Huang, Chiu 2011 (18 Nov deck, not rechecked) |
| 25 | Redundancy: the input stays in reach | D | Illustrative 5-bit example | own, 18 Nov deck |
| 25 | Redundancy: the input stays in reach | S | Sub-radix-2 search with calibration | Kuttner 2002; Liu, Huang, Chiu 2011 (18 Nov deck, not rechecked) |
| 26 | Tolerance: how big an error may be | D | Tolerance t i = sum of later weights + 1 - w i | own derivation, 29 Oct |
| 27 | Calibration: the right code | D | Illustrative 5-bit example | own, 18 Nov deck |
| 27 | Calibration: the right code | S | Sub-radix-2 search with calibration | Kuttner 2002; Liu, Huang, Chiu 2011 (18 Nov deck, not rechecked) |
| 28 | Calibration: external signal, fit, LUT | U | External calibration with a LUT | owner, 18 Nov |
| 28 | Calibration: external signal, fit, LUT | ? | Number of raw decisions: 12 or 13 | open (MATLAB step 8) |
| 28 | Calibration: external signal, fit, LUT | S | Least-squares weight fit with a known sine | JSTS 2019; Li, Wang, Temes 2012 (18 Nov deck) |
| 28 | Calibration: external signal, fit, LUT | S✓ | Wang 2026 calls calibration with an injected sine not viable in an integrated ultrasound ASIC | Wang 2026 MSc thesis p. 11 |
| 29 | What sets the CDAC size | D✓ | Matching limit (binary) per matching case (values in the deck); smallest capacitor 512 × 35 fF = 17.9 pF | recomputed |
| 29 | What sets the CDAC size | D | Thermal noise allows less than 0.6 pF | 18 Nov deck, not rechecked |
| 29 | What sets the CDAC size | ✗→ | 94 pF | 18 Nov deck slide 25 |
| 30 | Charge halving: steps below one unit | S | Charge halving: Craninckx 2007 Fig. 13.5.3; Malki 2014 Fig. 10 p. 1180 | from the 18 Nov deck |
| 31 | What sets the CDAC size | D✓ | Binary matching (worst case) → 17.9 pF → 2.24 pF (64 units of 35 fF) (values in the deck) | recomputed |
| 31 | What sets the CDAC size | ✗→ | 94 pF; 67 units for 2.2 pF (64 carry the charge, 3 more only share it); "about 40 times" | 18 Nov deck slide 27 |
| 32 | Capacitors of one tile: each step, to scale | D✓ | Memory cell and all capacitors per step at V REF 200 mV; the first step depends on the foundry worst case (values in the deck) | recomputed |
| 32 | Capacitors of one tile: each step, to scale | ✗→ | Area in mm² and share of the chip removed: they need the capacitor density (PDK data) | 18 Nov deck slide 28 |
| 33 | α = 1: a little area buys comparator room | D✓ | At C DAC 2.24 pF: memory cell 112 → 280 fF; all memory cells 79 → 197 pF; V REF 200 → 500 mV; noise counts 3.5 × → 2 × | recomputed |
| 33 | α = 1: a little area buys comparator room | S | Rabuske 2016 Fig. 2 p. 1412: little extra gain beyond α of about 1 | 18 Nov deck, to check |
| 33 | α = 1: a little area buys comparator room | U | α = 1, V REF 0.5 V | owner, 18 Nov |
| 33 | α = 1: a little area buys comparator room | ✗→ | Plate areas in mm² removed (capacitor density is PDK data) | 18 Nov deck slide 32 |
| 34 | Cell mismatch puts tones in the band | S✓ | Memory-cell mismatch repeats with period M / fS; Chen subtracted a recorded pattern off chip | Chen 2018 PhD thesis pp. 110 to 111 |
| 34 | Cell mismatch puts tones in the band | S✓ | Tones at fS / 8 and harmonics measured before that correction | Chen 2018 PhD thesis p. 122 |
| 34 | Cell mismatch puts tones in the band | D✓ | Zaan: k × 40 MHz / 22 = k × 1.82 MHz; in 7 to 13 MHz: 7.27, 9.09, 10.91, 12.73 MHz | recomputed |
| 34 | Cell mismatch puts tones in the band | U | The AI back end can probably learn the fixed pattern | owner, not verified |
| 34 | Cell mismatch puts tones in the band | E | Tone level with MIM memory cells | workbench tones page, not yet trusted |
| 34 | Cell mismatch puts tones in the band | U | Read-slot gain calibration | open |
| 36 | Full precision: every tread on the line | D✓ | 12 decisions with the true weights give about one level per LSB at uneven heights; at full precision the error stays within about ±½ LSB: error power 0.084 LSB² (1/12 = 0.083) | own simulation 4 Dec, 300 chips; figure: one MOM worst-case chip |
| 36 | Full precision: every tread on the line | A | Perfect calibration: the weights are known exactly | assumption |
| 36 | Full precision: every tread on the line | E | Weights 200 160 80 40 16 16 8 4 2 1 1 (12 decisions) | workbench estimate (MATLAB step 7b), not yet trusted |
| 37 | Rounded on chip: treads leave the line | D✓ | Rounding the calibrated sum to 10 bits: doubled and skipped codes; error power 0.084 → 0.147 to 0.167 LSB² | own simulation 4 Dec, 300 chips per case |
| 37 | Rounded on chip: treads leave the line | D✓ | Chips with a missing code after rounding (12 decisions), per matching case (values in the deck) | own simulation 4 Dec |
| 37 | Rounded on chip: treads leave the line | D✓ | With the design weights (whole numbers) rounding adds nothing: the second quantisation comes only from non-integer calibrated weights | own simulation 4 Dec |
| 37 | Rounded on chip: treads leave the line | D | Agrees with MATLAB step 8: 12 decisions give missing codes from the rounding, 13 do not | MATLAB step 8 |
| 37 | Rounded on chip: treads leave the line | D | Two quantisations add: σ² = (w last² + 1) / 12 LSB² | own derivation, 18 Nov backup; agrees with this simulation |
| 38 | Two ways to avoid the second rounding | D✓ | ENOB with 0.048 LSB² other noise: 12 decisions + on-chip LUT 9.32 to 9.39; raw decisions 9.67; 13 decisions (½ LSB last step) 9.56 to 9.57 | own simulation 4 Dec; other noise implied by the 26 Nov hand budget (9.67) |
| 38 | Two ways to avoid the second rounding | D✓ | Data per tile: 10 × 40 MS/s = 400 Mb/s; 12 × 40 MS/s = 480 Mb/s | recomputed |
| 38 | Two ways to avoid the second rounding | D✓ | Foundry baseline: binary without calibration 9.46 beats 12 decisions with an on-chip LUT 9.39 | own simulation 4 Dec (notes only) |
| 38 | Two ways to avoid the second rounding | U | Output is 10 bits | owner rule; raw output conflicts with it (question 2) |
| 38 | Two ways to avoid the second rounding | ? | 13 decisions must fit in 25 ns | Part 5 |
| 40 | A quiet, fast comparator costs power | S✓ | Li 2024: 184 µV rms noise, 0.84 pJ per comparison (schematic) | Li 2024 MSc thesis Table 3.2 p. 31 |
| 40 | A quiet, fast comparator costs power | D✓ | Energy ∝ 1 / σ² at equal speed: 2.8 pJ at 100 µV, 11.4 pJ at 50 µV; × 14 × 40 MS/s = 1.6 and 6.4 mW | recomputed, first order |
| 40 | A quiet, fast comparator costs power | A | Same topology and speed as Li; a faster comparator needs more current on top | assumption |
| 40 | A quiet, fast comparator costs power | D✓ | Noise counts (1 + α) / α = 2 × at α = 1 | recomputed |
| 40 | A quiet, fast comparator costs power | U | Noise target open (45 to 100 µV); offset by background calibration | owner, 23 Nov |
| 41 | One bit: the clock loop and the charge race | D✓ | Bit cycle = t1 + max(t2 + t3 + t4, t5 + k·τ); window = t2 + t3 + t4 - t5 | derived 3 Dec, rechecked 4 Dec |
| 41 | One bit: the clock loop and the charge race | D✓ | k = ln 2048 = 7.62 for half an LSB after a full-scale step | recomputed |
| 41 | One bit: the clock loop and the charge race | S✓ | Self-timed loop as in Chen | Chen 2018 PhD thesis p. 107 |
| 41 | One bit: the clock loop and the charge race | ? | τ of the CDAC switch | not sized yet |
| 42 | CMP CLK sets the pace, not redundancy | D✓ | Binary 11 looks at full settling against 13 redundant looks at 3.7 τ: the redundant conversion is not shorter (percentages in the deck) | recomputed 4 Dec at tt, τ = 40 ps (A) |
| 42 | CMP CLK sets the pace, not redundancy | E | 3.7 τ per step with the redundant weights | workbench, MATLAB step 7b |
| 42 | CMP CLK sets the pace, not redundancy | ✗→ | "More decisions, yet not slower" assumed settling after each decision; in the self-timed loop settling overlaps the clock path | 18 Nov deck slide 24 |
| 43 | 13 fit on schematic, 12 after layout | S✓ | Li 2024 comparator: t1 276 ps at LSB/2 and 367 ps at σ/10, reset 80.5 ps (schematic); 310, 431, 137 ps post-layout | Li 2024 MSc thesis Tables 3.2 and 3.3, pp. 31 to 32 |
| 43 | 13 fit on schematic, 12 after layout | D | Own clock path and logic delays at ss | own Cadence runs (local, not shown) |
| 43 | 13 fit on schematic, 12 after layout | A | Li's times scaled to ss; layout slowdown with Li's ratios; read slot; 3 hard looks | assumptions |
| 43 | 13 fit on schematic, 12 after layout | D✓ | 12, 13 and 14 decisions fit on schematic; after layout 12 fits, 13 and 14 do not | recomputed 4 Dec |
| 43 | 13 fit on schematic, 12 after layout | U | The slow corner of our process is slower than at most foundries | owner, not verified |
| 43 | 13 fit on schematic, 12 after layout | ? | Spare time at ss for a slow decision, or a timeout | owner to decide |
| 44 | Zaan in one picture: blocks and power | S✓ | Chen: beamforming ADC 1.58 mW per subarray | Chen 2018 PhD thesis p. 120 |
| 44 | Zaan in one picture: blocks and power | D✓ | 1.58 mW × 40/30 × 14/11 = 2.68 mW | recomputed |
| 44 | Zaan in one picture: blocks and power | D✓ | Reference: 1.8 V × 2.24 pF × 0.5 V × 40 MS/s = 0.08 mW | recomputed |
| 44 | Zaan in one picture: blocks and power | D✓ | Total 4.4 to 9.1 mW per tile, 0.27 to 0.57 mW per element | recomputed |
| 44 | Zaan in one picture: blocks and power | A | Comparator counted on top of Chen's ADC power (Chen's own comparator counted twice: conservative) | assumption |
| 45 | Plan to tape-out: the order of the blocks | U | Tape-out 31 March 2027 | owner |
| 45 | Plan to tape-out: the order of the blocks | D | Order of the blocks | own proposal from the 18 Nov plan; to agree with Frowin |
| 46 | Three questions for you | U | Calibration decided external with a LUT | owner, 18 Nov |
| 46 | Three questions for you | S✓ | Wang 2026: external sine not viable in an integrated ultrasound ASIC; on-chip calibration | Wang 2026 MSc thesis p. 11 |
| 46 | Three questions for you | S✓ | On-chip calibration costs +28 % ADC core area in Wang's design | Wang 2026 MSc thesis p. 50 |
| 49 | Receive steering: ±15° per tile | D | MATLAB study of two neighbouring apertures | own, 18 Nov deck |
| 49 | Receive steering: ±15° per tile | U | ±15° per tile, approved by Yahua | 18 Nov deck |
| 50 | A wrong decision is repaired too | D | Illustrative 5-bit example | own, 18 Nov deck |
| 51 | Backup: 12.5 ns steps with 25 ns cells | D | Cell count with 12.5 ns steps stays 22 | own, 18 Nov deck |
| 51 | Backup: 12.5 ns steps with 25 ns cells | S | Subarray beamformer paper, Fig. 4 | from the 18 Nov deck |
| 52 | Backup: delay quantisation | D✓ | Worst sidelobe recomputed: exact -13.1, 25 ns -6.6, 12.5 ns -9.5, 6.25 ns -11.2 dB (to the ideal peak) | array factor, 4 Dec |
| 53 | Offset can be trimmed, Chen 2018 | S | Background offset calibration p. 3058, Fig. 18 p. 3060 | Chen 2018 JSSC, from the 18 Nov deck |
| 53 | Offset can be trimmed, Chen 2018 | S✓ | Convergence about 120 cycles, 6 LSB to -1 LSB | Chen 2018 PhD thesis p. 123 |
| 53 | Offset can be trimmed, Chen 2018 | U | Offset by background calibration | owner, 23 Nov |
| 54 | Backup: why the last step is ½ LSB | D | Two quantisations add: σ² = (w last² + 1) / 12; loss 0.5 bit (1 LSB last step), 0.16 bit (½ LSB) | own derivation and workbench, 18 Nov deck |
| 54 | Backup: why the last step is ½ LSB | D✓ | Agrees with the 4 Dec simulation: 12 decisions 0.15 to 0.17 LSB², 13 decisions 0.104 LSB² | recomputed 4 Dec |
| 54 | Backup: why the last step is ½ LSB | S | Patent US 11,190,201 states the non-integer weight problem | 18 Nov deck, not rechecked |
| 55 | Backup: measurement points, a first draft | S✓ | Chen: test signals on transducer pads; comparator outputs to the chip edge over a 1.5 Gb/s LVDS link; ripple recorded and subtracted | Chen 2018 PhD thesis pp. 107 to 111, 121 to 123 |
| 55 | Backup: measurement points, a first draft | S✓ | Tan: test input with enable at the AFE input, test output after the TGC | Tan 2016 MSc thesis p. 55 |
| 55 | Backup: measurement points, a first draft | S✓ | Wang: three separate supplies; FPGA over GPIO with mode pins and calibration flags | Wang 2026 MSc thesis pp. 51, 57 |
| 55 | Backup: measurement points, a first draft | D | The eight points are a draft, not designed | own, 4 Dec |

# Architecture review, Smart Ultrasound group (Fri 11 Dec 2026)

First investigation (4 Dec), not yet agreed with the owner. Starting point: the company architecture review of 18 Nov (51 slides; the file is the owner's, not in the repo). The new audience is the Smart Ultrasound group: new to the idea of Zaan, home of Chen 2018, and interested in measurement points (Zehou's AFE review, 27 Nov).

Update 4 Dec: the deck is built (local, not in the repo). Every claim on it, with its status, is in `REVIEW_ACCURACY.md`. Changes against section 3: the memory-cell tones moved to part 3 (matching), and a backup index follows the thank-you slide.

Update 4 Dec (redo): deck rebuilt on feedback, see `WHERE_WE_ARE.md`. Main flow: system and prior art; charge-sharing SAR with charge balance, price 1 (to scale) and price 2; the size story in the 18 Nov order with corrected numbers; from 12 decisions to 10 bits (ladders); current research: comparator, two loops, timing; power, plan, questions. Removed: decided and open. Measurement points moved to the backup as a draft.

Status codes: S paper and page, D derived, A assumption, U owner decision.

## 1. New since 18 Nov

- Decisions (U): alpha = 1 (V REF 0.5 V); Guo reservoir reference, V REF external; no MOS CDAC; external calibration with LUT (18 Nov); comparator offset by background calibration as Chen 2018 (23 Nov); ENOB below 9.5 accepted, new target not set; CDAC in MOM, memory cells in MIM (27 Nov); redundancy and calibration stay in the CDAC (2 Dec).
- Matching (2 Dec): the foundry says the MOM mismatch model is predictive, not based on silicon, and advises a baseline and a worst-case coefficient; the MIM model is silicon based. At the same capacitance MOM matches between about 2 times better and 1.6 times worse than MIM (D). A binary 10-bit CDAC fails in every silicon case (D); redundancy with calibration still covers it (w design leaves room at every decision; workbench estimate, not yet trusted). Matching numbers may be shown in this review (owner, 4 Dec); they stay out of the repo (NDA).
- Timing (1 to 3 Dec): the self-timed loop measured at gate level (orange clock path and blue logic path, tt and ss; numbers local). Bit cycle = t1 + max(t2 + t3 + t4, t5 + k τ) (D). With Li 2024's comparator times, 13 decisions fit at ss on schematic, after a layout slowdown like his only 12 (D). Redundancy does not shorten the conversion in this loop (D). A slow decision is cut at the frame edge: about 1 ns spare at ss, or a timeout (U, open).
- Comparator: Li 2024 and Wang 2026 reuse Chen's double-tail comparator (published times, S). Our 50 µV at Li's speed costs about (184 / 50)² ≈ 14 times his energy (D): about 6.4 mW for 14 comparisons per sample at 40 MS/s, against about 1.6 mW at 100 µV (D, from 0.84 pJ, Li p. 31).
- Memory-cell tones: the 22-cell rotation repeats every 22 samples, so cell mismatch gives tones at k × 40 MHz / 22 = k × 1.82 MHz, four of them inside 7 to 13 MHz (D; mechanism in Chen 2018 PhD thesis p. 110). Read-slot gain calibration is open (U).
- Output word: the calibrated sum rounded to 10 bits is a second quantisation (12 or 13 decisions, open). Hand budget at 280 fF: on-chip LUT with 10-bit output ENOB 9.32, raw decisions off chip 9.67 (D, 26 Nov slide).
- Common-mode drift (30 Nov flag, Chen 2018 p. 3058): at alpha 1 the final common mode can land halfway between input and DAC common mode (D). To check.
- Top level (26 Nov slide): 3-terminal PMUT, two HV pulsers, T/R switch, attenuator, LNA 1 and 2, PGA, TGC, beamforming ADC 16 to 1.
- Measurement points: not in the 18 Nov deck; the group asks for them.

## 2. Outdated in the 18 Nov deck

| Slides | What is outdated | Change |
|---|---|---|
| 2 | Part 5 promises a test setup slide; there is none | Measurement points slide |
| 4 | ENOB about 9.5, SNDR 59.0 dB | ENOB below 9.5 accepted, target open |
| 5 | Reference pages 2872 to 2883 do not contain the pages cited in the notes (3053 to 3061) | Check the reference (probably pp. 3050 to 3064) |
| 17, 18, 25, 27, 28, 48 | Built on the MIM matching coefficient and the MIM minimum unit | CDAC is MOM: foundry cases, MOM unit size; memory cells stay MIM |
| 24 | "More decisions, yet not slower" | Not true in the self-timed loop: settling overlaps the clock path, each extra decision costs a whole bit cycle. Replace with the bit cycle slide |
| 32, 47 | alpha 1 as an aim; V REF 200 mV as a working figure | Decided: alpha 1, V REF 0.5 V; C M 280 fF is a start value (A) |
| 33 | Offset calibration as an option | Decided (23 Nov). New choice: offset comparison every conversion or during transmit only |
| 34 | Noise budget for ENOB 9.5 | Target open; the 10-bit output rounding alone caps ENOB near 9.3 (workbench estimate) |
| 35 | MOS CDAC as a question | Decided no: one line on the decisions slide |
| 36, 43 | Weight plan; candidate weights 216 128 72 ... | Done in MATLAB 7b: 200 160 80 40 16 16 8 4 2 1 1 (workbench estimate); rerun with the foundry MOM cases |
| 37 | "How to fit everything in 25 ns? Next step to study!" | Studied: timing slides |
| 40 | Comparator 2 mW at 100 µV | 1.6 to 6.4 mW for 100 to 50 µV (D) |
| 41 | Plan to the design review, Nov to Jan | Plan to tape-out, 31 March 2027 |
| 42 | Company contact | Own contact |
| 44 | Offset example with alpha 0.4 numbers (1 LSB 1.75 fC) | Redo at alpha 1 (1 LSB 4.375 fC) |
| 50 | 13 decisions as given | 12 or 13 open; use the 25 Nov second-quantisation slides |
| 51 | References | Add Li 2024, Wang 2026, Tan 2016, Rabuske 2017 (book), foundry matching note |
| all | Company template, "Confidential", PDK name on 17 and 51 | Check what the group may see |

Still good: 6 to 9 (steering, 22 cells, 12.5 ns step), 11 to 15 (charge sharing and its two prices), 19 to 22 (binary loses codes, redundancy, calibration, tolerance), 30 and 31 (alpha), 39 (reference), 45, 46, 49.

## 3. Proposed deck (about 18 main slides, was 42)

The group knows Chen 2018 and Zehou's AFE but not Zaan: system first, then only what Zaan changes from Chen, then the new results, measurement points and questions.

1. Title
2. Three questions I want your view on
3. Top-level architecture: where the beamforming ADC sits after Zehou's AFE (26 Nov slide)
4. The specification in four numbers (ENOB target open)
5. Chen 2018 to Zaan: what stays, what changes (30 to 40 MS/s, 9 to 16 channels, 8 to 22 cells, 12.5 ns steps, alpha 0.4 to 1, ping-pong to reservoir, binary to redundancy with LUT)
6. Beamformer: ±15°, 22 cells, 12.5 ns (old 6, 8, 9)
7. Charge sharing and its two prices (old 11, 14, 15)
8. Decisions since 18 Nov, with dates
9. New: matching, foundry cases at the same capacitance (professor deck, slide 2)
10. Redundancy with calibration: what it repairs, and what it does not (speed)
11. New: the self-timed loop and the bit cycle
12. New: 12 or 13 decisions: what fits in 25 ns, what each costs
13. Comparator: noise against energy; offset calibration (decided)
14. New: memory-cell tones and the options
15. New: where the bits are combined (26 Nov slide)
16. New: measurement points
17. Power (updated) and plan to tape-out
18. Open decisions and questions for the group

Backup: tolerance (22), offset (44, redone), 12.5 ns half steps (46), V REF (47, redone), matching (48, redone), delay quantisation (49), second quantisation, references.

## 4. Measurement points

What it means: a measurement point is a place where a known signal can be put in (control) or a block's result read out (observe), so each block can be tested alone and a fault traced to one block. Each one costs pads, area or load on a sensitive node, so each is chosen for a claim the measurement must prove.

What the group did before (S, printed pages):
- Chen 2018 PhD thesis, ch. 5: test signals wire-bonded to RX transducer pads, so the whole chain is measured and the AFE sets the noise floor, SNDR 51.8 dB (pp. 121, 123). The comparator outputs CPout+/- are buffered to the chip edge, where the decisions are recovered and sent over a 1.5 Gb/s LVDS link to an FPGA (pp. 107 to 109, 121); the link was tested alone with an on-chip PRBS generator (p. 123). The memory-cell ripple at fS/8 was recorded with grounded inputs and subtracted off chip (pp. 110 to 111, 122). The offset calibration was shown converging in about 120 cycles, from 6 LSB to -1 LSB (p. 123). Beamforming was shown with four subarrays at programmed delays (30 to 210 ns) on one common 2 MHz burst (p. 123).
- Tan 2016 MSc, design for testability (p. 55): an analog test input at the AFE input with an enable signal, an analog test output after the TGC, and slow parallel ADC outputs next to the fast serial ones.
- Wang 2026 MSc (pp. 51, 57 to 60): analog, digital and comparator on three separate supplies; an FPGA drives mode pins and calibration clocks over GPIO and reads flags (which bit is calibrated, which phase); calibrated weights read out per bit. Two setup problems cost 3 dB (driver oscillation aliased into the band) and 1 to 2.7 dB (generator switching its attenuator range).
- Methods: sine with coherent sampling and an FFT for SNDR and ENOB; code histogram for DNL and INL (IEEE Std 1241).

Proposal for Zaan (D, to discuss):

| # | Point | What it proves | Cost |
|---|---|---|---|
| 1 | Test input onto the memory-cell input, AFE switched off | ADC alone: ENOB, DNL and INL; also the input the external LUT calibration needs | 2 pads; a switch on the memory-cell input (capacitance, injection, leakage). Could share Zehou's AFE output test pad |
| 2 | That input to all 16 channels; per-channel enable; delays over the serial interface | Delay and sum, steering, channel mismatch | Test bus capacitance on 16 inputs; enable logic |
| 3 | Raw decisions out (12 or 13, plus the offset comparison) | Real weights for the LUT; every decision visible | Full rate about 0.5 Gb/s per tile, or a slow output of every k-th sample, or a capture memory |
| 4 | Slot marker: one bit for read slot 0 | Memory-cell tones per slot; read-slot calibration | One bit in the stream |
| 5 | Offset calibration on, off and freeze | Convergence and residual offset (as Chen) | Control bits |
| 6 | Sample clock swept from outside; a "done in time" flag; a trim on the clock path delay | Timing margin at each corner, settling window, τ on silicon | Flag: one bit. Trim: a few taps and a multiplexer |
| 7 | Separate supplies: comparator, SAR logic, memory cells and drivers, reference | Power per block, figure of merit | Pads |
| 8 | V REF pin (already external) | Reference charge and its servo | None extra |
| Not | No probe on the summing node | | A buffer adds capacitance (lower alpha), kickback and noise. The decisions already read the node |

Draft slide: block chain from AFE to output across the top with numbered markers at each point; below it the table (point, what it proves, cost); bottom line: "Every point serves a claim; the summing node is read through the decisions."

To agree with the group: the chip's output path (serial link like Chen, or GPIO to an FPGA like Wang); the pad budget and what is shared with Zehou; who builds the PCB and FPGA setup (reuse Wang's?); whether calibration stays external (next section).

## 5. Flags and questions

- Calibration (contradiction): Wang 2026 (same group) writes that calibrating with an injected pure sine "is not viable when the ADC is targeted for integration in an ultrasound ASIC" (p. 11) and calibrates on chip, at +28 % ADC core area in his design (p. 50). Zaan decided external calibration with LUT (18 Nov). External: cheap on chip, needs points 1 and 3 and a clean sine for every chip. On chip: no test signal, more area, a thesis block of its own. Owner to decide; the group will ask.
- Timing numbers from the own Cadence runs are PDK based: may they be shown, like the matching numbers? Otherwise Li's published times and ratios.
- Template: company template with "Confidential" footer: which template for the group?
- Owner's remark "redundancy may not help us here", read as: it does not shorten the conversion (D), and it does not repair mismatch by itself, only with the calibration. To confirm.
- Length of the review slot: sets the number of slides.

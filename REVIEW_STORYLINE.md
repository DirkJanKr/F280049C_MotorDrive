# Architecture review: the storyline (owner, 8 Dec 2026)

The order of the design story for the review. Each slide answers one question, and its answer is what the next slide needs: cause, then effect. Anyone in the room should be able to follow the design in this order.

Status: S paper and page, D derived, A assumption, U owner decision. Numbers from the PDK stay in the local deck and `local-data/`, not here. Model results are MATLAB estimates, not yet trusted.

Before the chain: title, the three questions, top-level architecture, Chen 2018 to Zaan, charge sharing in one slide (`REVIEW_PLAN.md` section 3, slides 1 to 7).

## Rev 2 order (8 Dec, after the owner's comments on the draft deck)

The local deck (`Architecture_Review_Zaan_11-12_rev2.pptx`, scratchpad, not committed: it holds local numbers) follows this order. No questions on the slides; part titles are statements.

- Intro: title, contents, top-level architecture (redrawn), four numbers, Chen 2018, beamformer, 22 cells, charge sharing, why we stay in the charge domain, reference with a reservoir, CDAC in MOM and memory in MIM.
- Part 1, the CDAC size: start from Chen 2018 (alpha 0.4, V REF 200 mV, so C M = C DAC / 20); conventional sizing with the formula C DAC >= (3072 A C)^2 fF; the smallest MOM unit (mismatch, memory cell size); binary cannot repair; redundancy; calibration (right code, LUT; back to 10 bits on chip or raw out: not decided); what sets the CDAC size; charge halving; why 4 LSB per unit (mismatch of one unit in the 1 LSB tail, no offset).
- Part 2, the memory cells and the comparator: tile capacitors per step with percentages (alpha 0.4); price 2, the comparator sees less; alpha penalty; offset trimmed (Chen); offset can be trimmed, noise cannot; a quiet, fast comparator costs power (Li 2024, Wang 2026, Chen 2018); alpha = 1 buys room; memory mismatch is not the limit.
- Part 3, decisions in 25 ns: the 25 ns graph (offset comparison right after the node short, Chen p. 118; or only in transmit); the two loops (comparator clock sets the pace); frame and bit cycle; window left for settling; at most 12 decisions.
- Part 4: tolerance formula (moved here); weights without an offset column; tolerance left for settling; spend the leftover.
- End: Zaan in one picture, DFT test points, plan as a month timeline, open decisions, backup.

## Part 1: how big must the CDAC be?

1. **Matching.** The MOM matching at the foundry's worst-case coefficient is poor, so a plain binary CDAC would need a very large area. Backing: step 08 (DNL formula), foundry advice of 2 Dec. S (foundry), D.
2. **Smaller area, at a price.** We take a smaller CDAC; then the mismatch errors exceed half an LSB: DNL errors and missing codes. Backing: step 08. D.
3. **Redundancy.** Redundant steps let later decisions repair an earlier wrong one; the LUT puts the real weights back (calibration decided 18 Nov). Backing: steps 09 and 10, Rabuske 2017. S, D, U.
4. **The unit.** The smallest MOM unit C u sets the CDAC: C DAC = Q FS / (4 V REF), with Q FS = N ch C M V FS. So the total CDAC area follows. Backing: step 06. D.

## Part 2: how big must the beamformer memory be?

5. **The CDAC sets the memory capacitor.** One unit carries n u = 128 C u V REF / (C M V FS) LSB (N ch = 16), so C M = 128 C u V REF / (n u V FS) and the CDAC has 512 / n u units plus redundancy. Charge halving makes n u larger: fewer units and a smaller C M. Backing: steps 06 and 08. D.
6. **Why stop at 4 LSB per unit.** n u must be a power of two (halving). The halving tail below the last unit step reaches exactly 1 LSB of tolerance, whatever n u is, and one unit's mismatch must fit in it. At 8 LSB per unit the offset buffer of the weights shrinks to about a quarter (12b runs, numbers local); a 13th decision does not help, because it lands above the tail. Backing: step 12b, runs of 8 Dec. D; owner to confirm n u = 4.
7. **Alpha 1 instead of 0.4.** alpha = 2 V REF / V FS, so alpha = 1 gives V REF = 0.5 V (decided). The lowest V REF that alpha >= 1 allows also gives the smallest C M (C M = 32 C u V REF / V FS) and the strongest plain NMOS switch (overdrive about 0.69 V at 0.5 V, 0.22 V at 0.9 V; generic V TH, A). Doubling V REF and C M gains little: same CDAC, double memory area, four times the reference energy, and 1.0 V is a weak switch point. Backing: step 06, 8 Dec derivation. D, U. Owner note: compare with "Chao 0.5 V" (to clarify).
8. **Memory area known; its mismatch is not the limit.** Gain tones from cell mismatch, sigma C² / (2 N ch) (M - 1) / M, are about -55 dB even at 1 % cell mismatch. The transducer's own spread puts a clutter floor of sigma g² / N ch = -27 to -21 dB under the beam (Xiaoxi, 8 Dec: transmit sensitivity CV 17 to 36 %). So no scrambling for gain tones and no larger C M for matching. What stays: the offset pattern from switch injection, at most 0.16 fC per cell (step 05; Cadence to do). Backing: steps 04 and 05, Kurosawa 2001 p. 266, `THESIS_SOURCES.md`. S, D, A.

## Part 3: how many decisions fit in 25 ns?

9. **Comparator offset is handled by calibration** (Chen 2018 background calibration, decided 23 Nov). It is not a design driver, but it still costs one comparison slot in the 25 ns and part of the redundancy (residual offset s os = 2 LSB, A; step 12b). Backing: Chen 2018 pp. 118 and 123. S, U, A.
10. **The frame.** t read + t short + t rst + (N + 1) t cycle + spare <= 25 ns: first everything that is not a bit (read, node short, CDAC reset, the offset comparison, spare), then the bit cycle t cycle = t1 + max(t2 + t3 + t4, t5 + k tau). Backing: step 11, timing plan in `WHERE_WE_ARE.md`. D.
11. **What is left for settling.** From the ss 85 °C Cadence runs: the window t2 + t3 + t4 - t5 per bit (numbers local). Backing: Cadence orange and blue paths. D.
12. **Result: at most 12 decisions; the output stays 10 bits.** Open: with an on-chip 10-bit LUT, 12 decisions give missing codes from the second rounding (step 08, step 21); 13 do not fit. Owner to decide. D, U.

## Part 4: the weights and the leftover

13. **The weights.** Every step covers its mismatch at the worst-case coefficient (the floor); the list leaves the largest buffer for what is unknown before silicon (offset, settling). Show the mismatch per step. Backing: steps 12 and 12b (`chosen_weights.m`). D.
14. **Tolerance left for settling.** Per decision: room = tolerance - mismatch - offset part - margin; the shortest common wait follows (12b section 4, step 17). D.
15. **Spend the leftover.** Smaller CDAC switches: less charge injection, lighter gate load, so a shorter t5; keep a margin for safety. Backing: steps 16 and 17; Cadence piece C (one CDAC step, switch pair into the comparator nodes). D, U.
16. **Then the design phase.** Plan to tape-out, 31 March 2027.

## End of the deck

Open decisions and questions for the group; backup slides (`REVIEW_PLAN.md` section 3).

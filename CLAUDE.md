# Zaan workbench: map for a new session

Project: MSc thesis of Dirk-Jan. Current state and to-do list: `WHERE_WE_ARE.md` (read first, keep it updated). Quotes for the thesis with pages: `THESIS_SOURCES.md` (add to it when he gives a quote). Charge-sharing SAR ADC with merged delay-and-sum beamformer, 180 nm BCD, tape-out 31 March 2027. App in `SAR_ADC_Simulator/`. Latest work is on branch `claude/eloquent-euler-ye7yx0` (8 Dec): a new session merges it into its own branch first. No pull request unless asked. Architecture review: the storyline is in `REVIEW_STORYLINE.md`.

## Rules that always hold

- Plain answers. Formulas in full, with symbols and units. Never present a derived value as established.
- Every value has a status: S (paper and page), D (derived), A (assumption), U (owner decision). Defaults are the owner's values. Unknown stays unset.
- Flag contradictions, do not resolve them silently; say what each option costs.
- Text in the interface and docs: sentence case, no em or en dashes, no underscores in labels, charge in fC.
- The PDK and foundry numbers used in this project (matching coefficients, Monte Carlo results, Cadence timing, device sizes) are not under NDA (owner, 9 Dec): use them in chat, docs, decks and the claude.ai project. Raw imported files (model files, databook extracts) still live in `SAR_ADC_Simulator/local-data/` (git ignored).
- Do not propose quadrature sampling at fs = 4 f0. Do not add an LPF, input driver, FPGA or TGC block to the ADC model. No dynamic receive focusing or multi-line receive. Chen 2018 and MIT values are not the owner's specification.
- Ground truth for formulas: Rabuske 2017 (book). Then Chen 2018, Guo 2024, Malki 2014.
- Output word not decided (10 Dec): 12-bit raw out or a 10-bit word; the workbench defaults to 12-bit raw. No ENOB target is set (18 Nov): no page judges against one.
- The workbench is not the design. Never quote its outputs (for example the CDAC weights 200 160 80 …, 12 decisions, 3.7 τ) as "the design"; call them workbench estimates, not yet trusted, until Dirk-Jan has checked them with his own scripts or Cadence.
- Models grow in small steps from the standard simple model (CDAC: every step settles 7.6 τ, one wait for all). Add a non-standard part (for example a wait per step) only after Dirk-Jan decides. Question what earlier models assumed; do not carry it over unchecked (7 Dec).
- Keep usage low: few tool calls, short reports.
- English: when Dirk-Jan writes in a Dutch way, correct it very briefly at the end of the answer (his phrase → correct phrase, a few words on why). Only the clear cases, at most three per message.
- When explaining code or a method: tell it as a short cause-and-effect story (oorzaak gevolg), top-level idea first, then follow the flow of the code in plain words, without code. Like the architecture review.
- When explaining a circuit: follow the charge. Which node capacitance holds charge, which channel lets it flow, how that changes the next gate voltage. Justify every transistor region with numbers: off if V GS < V TH; triode if V DS < V ov = V GS - V TH; saturation if V DS >= V ov. No lists of 'X drives Y'.
- MATLAB work lives in `Zaan_MATLAB/`: small steps in `steps/`, all in charge (Q = Q+ - Q-), order and status in `DESIGN_FLOW.md`. Workbench changes discussed but not built are listed in `SAR_ADC_Simulator/docs/workbench-backlog.md`.

## Where things are (all under `SAR_ADC_Simulator/`)

| What | Where |
|---|---|
| Workbench entry | `zaan_workbench.html`, `css/workbench.css` |
| Shell, menu, summary bar | `src/workbench/app.js` |
| Every user value, with status | `src/workbench/values.js` |
| Values to model parameters, the context every page reads | `src/workbench/design.js` (`design(values, ui)`) |
| Side panel groups per page | `src/workbench/designSide.js` |
| Question and answer at the top of each page | `src/workbench/leads.js` |
| Progress page content (where the design stands, with links); keep in step with `WHERE_WE_ARE.md` | `src/workbench/progress.js`, page `pages/progress.js` |
| Comparator specification and Cadence results | `pages/comparator.js` |
| Beamformer tones (gain and charge injection), page `pages/tones.js` | `src/zaan/model/tones.js`; test `test/tones.test.mjs` |
| Weights from the needs (port of MATLAB 7b), time table | `src/zaan/model/weightBuilder.js`; test `test/weight-builder.test.mjs` |
| One set of names for alpha, C DAC, C node | `src/workbench/names.js` |
| Noise budget lines | `src/workbench/budget.js` |
| Checks (pass, warn, fail) | `src/workbench/checks.js` |
| Formula pop-ups | `src/workbench/formulas.js` |
| Weights and presets | `src/workbench/weights.js` |
| One page per file | `src/workbench/pages/*.js` (`optimizer.js` and `sarOptimizer.js` are not in the menu) |
| Helpers for pages | `src/workbench/kit.js`, plotter `src/ui/plot.js` |
| Charge model, CDAC, steps | `src/zaan/model/cdac.js`, `steps.js`, `chargeSar.js` |
| Matching and Monte Carlo | `src/zaan/model/matching.js`, `montecarlo.js` |
| Timing: bit cycle from numbers 1 to 5, decisions that fit (`asyncCycle`) | `src/zaan/model/timingBudget.js`; page `pages/timing.js` |
| Levers: each candidate setting through the whole model, gain against cost | `src/workbench/levers.js`; page `pages/levers.js`; test `test/levers.test.mjs` |
| Reference charge | `src/zaan/model/reference.js` |
| ngspice bridge and runs | `spice/*.mjs`; results in `src/workbench/data/*.json` |
| MATLAB | `matlab/*.m` (not run yet) |
| Tests | `test/*.test.mjs`, run `npm test` in `SAR_ADC_Simulator/` |
| Audit reports | `docs/audit/` (theory, coupling, interface, fixes applied) |

## Page ids (URL hash)

cockpit, levers, progress, system, balance, budget, power, why, redundancy, sar, levels, matching, mismatch, offset, comparator, beamformer, tones, chen, logic, timing, reference, iq, values, sources.

## How to work

- Start the server: `(node tools/serve.mjs >/dev/null 2>&1 &)`, then http://localhost:8080/zaan_workbench.html#timing. It can die between calls; restart it before a browser run.
- Run tests quietly: `npm test 2>&1 | grep -E "^# (pass|fail|todo)"`.
- Test first for model code. Existing tests must keep passing; `test/fixtures/coupling-baseline.json` guards the default numbers (regenerated 23 Nov for the new defaults). `test/matlab-sync.test.mjs` keeps the defaults equal to `Zaan_MATLAB/steps/zaan_constants.m`; audited numbers are tested with `test/legacy.mjs` (alpha 0.4, C M 112 fF).
- Source texts: extracts in the scratchpad `papers/`; PDFs in the uploads folder. Read only the pages a question needs.

## Looking at the page (screenshots)

- Crop to one card or section, not the whole page: use an element screenshot (`page.locator('#tbBars').screenshot()`), width 1440, scale 1.
- Full-page screenshots only once per round, and only to judge layout.
- Check numbers with a script that reads the page text, not with a picture.

## Publishing

- Whenever the workbench comes up, end the answer with its link (and say if the published copy is behind the code).
- Published copy: https://claude.ai/artifact/YAcP1X72rA5CthqjLP7jK8 (republish with the Artifact tool, same URL; list its files first if refused). Frozen copy, never touch: https://claude.ai/artifact/RuUJNq4TD6BAGHhbX5SA2p.
- The publish folder and its steps live in the session scratchpad and may be gone; rebuild from `zaan_workbench.html`, inlining `css/workbench.css`.

## Decided (owner)

alpha = 1 (V REF 0.5 V); Guo reservoir reference, V REF external; C M not set yet: it follows from the CDAC, alpha and the LSB per unit (9 Dec; 280 fF was the start value); no MOS CDAC; external calibration with LUT (review 18 Nov). Comparator offset: background calibration as Chen 2018 (extra comparison and charge pump), decided 23 Nov. ENOB below 9.5 accepted; the new target is not set. CDAC in MOM, memory cells in MIM (27 Nov). The MOM A C 0.0103 was a stand-in and is outdated: the foundry says the MOM model is not silicon-based and advises a baseline and a worst-case coefficient (pair coefficient 0.05 and 0.15 um, 2 Dec). Design with the worst case and the measured fm4m1 data: A C 0.034 (baseline) and 0.101 (worst case) per sqrt fF, MIM 0.050 (9 Dec). These matching values are fixed in the workbench (10 Dec): pair coefficient 0.05 um, MIM density 2 fF/um2, MOM density 0.4543 x MIM; only the case (baseline or worst) can be chosen. Redundancy and calibration stay in the CDAC (2 Dec).

## Open decisions (owner's, not decided)

12 or 13 decisions (MATLAB step 8: 12 gives missing codes from the rounding, 13 does not); read-slot gain calibration; receive focus and cells needed (known link not wired, formula change needs approval); switch resistance and sizing (needs the PDK); comparator architecture and its noise per decision (timing leaves about 1.8 to 2.1 ns per decision on average; comparator and logic delay not set).

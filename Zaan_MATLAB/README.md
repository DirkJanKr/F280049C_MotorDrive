# Zaan MATLAB

Behavioural model of the Zaan charge-sharing SAR ADC, built step by step, all in charge
(Q = Q+ - Q-). Runs in MATLAB and Octave, no toolboxes.

- `steps/s01_...m` to `steps/s21_...m`: the story, one question per step, in the order the
  design was decided. Read them in number order. Run one with F5, or section by section
  (Ctrl+Enter). Every file starts with where we are in the story, the question, the idea as
  cause and effect, how we got here (dates and decisions), the values with their status,
  and what you should see. Every step ends with a check (CHECK OK or PROOF OK).
- `steps/run_all_steps.m`: runs the whole story; the printout goes to `steps/local_run.txt`.
- `steps/zaan_constants.m`: every given value with its status (S, D, A, U). Each step runs it
  at the top. NDA values go in `steps/zaan_local.m` (git ignored), which it loads.
- Helper functions (one job each, explained in their header): see `DESIGN_FLOW.md`. The weight list every later step uses comes from `steps/chosen_weights.m` (step 12b).
- `steps/parked/`: methods we tried and parked (a wait per step, the weight search of 23 Nov).
- `DESIGN_FLOW.md`: the story map, the status of every step, and the old to new names.

Rule: a noise or error source enters the model only in its own step, where it is
explained and checked. Before that it can only appear as a placeholder, with its
assumption and what is needed to check it.

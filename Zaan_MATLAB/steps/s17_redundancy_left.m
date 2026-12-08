%% ========================================================================
%  STEP 17 of 21   HOW MUCH REDUNDANCY IS LEFT, AND WHAT COULD IT BUY?
%  (old name: step 9b)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 12 built the weights at 7.6 tau, so settling uses almost no
%    tolerance. Step 16 sized the switches for that. The tolerance that is
%    left over can be spent once: on settling (smaller switches), on offset
%    (step 18) or on noise. This step shows the settling option.
%
%  THE QUESTION
%    With every step at 7.6 tau, how much tolerance is left at each
%    decision? If all steps waited the same shorter time, how short could it
%    be, and how much larger may every R_on become?
%
%  THE STORY
%    1. Left over = tolerance - (mismatch + offset + settling), per decision
%       (steps 09 and 10). At 7.6 tau settling is 1/2048 of the step before.
%    2. One wait for all steps: n tau, so the settling part at decision k is
%       e^(-n) times the step before it. Shorten n until one decision keeps
%       only d_margin. That decision sets the wait for every step.
%    3. The last two decisions have no tolerance: their settling error goes
%       to the output and must stay below last_err (A).
%    4. Same window, fewer tau: tau = window / n, so every R_on may grow by
%       7.6 / n, and every switch may be 7.6 / n times narrower.
%    This is information only. Using it is your decision (7 Dec: stay at 7.6).
%
%  HOW WE GOT HERE
%    5 Dec  written with step 16.
%    7 Dec  now run on the standard list of step 12.
%
%  HAND CHECK (do this on paper)
%    A decision with tolerance 1 LSB, mismatch 0.5, offset 0.05, margin 0.2
%    leaves 0.25 LSB for settling. The step before it is 12 LSB:
%    e^(-n) x 12 <= 0.25  ->  n >= ln(48) = 3.9 tau.  7.6 / 3.9 = 1.95.
%
%  THE VALUES THIS STEP USES
%    weights standard_weights.m (D); v_os 1 mV (A); d_margin 0.2 LSB (A);
%    last_err 0.1 LSB (A); 200 chips, seed 1.
%
%  WHAT YOU SHOULD SEE
%    The leftover per decision, the shortest common wait, the factor for
%    R_on, and "CHECK OK" for 200 chips at that wait.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    How much room there is. Step 18 spends the same room on offset instead.
%  ========================================================================

clear; close all; clc;
zaan_constants;
chosen = standard_weights();
w      = chosen.weights;


%% 1) Left over at 7.6 tau
errors = errors_per_decision(w, exp(-n_set), v_os);
fprintf('weights %s, every step %.1f tau, offset %.2f mV\n\n', num2str(w), n_set, v_os*1e3);
fprintf(' dec  step before  tolerance  mismatch  offset  settling  left over [LSB]\n');
for k = 1 : numel(errors.tolerance)
    step_before = NaN;
    if k > 1
        step_before = w(k-1);
    end
    if errors.tolerance(k) > 0
        left_over = sprintf('%8.2f', errors.tolerance(k) - errors.need(k));
    else
        left_over = '    none (to the output)';
    end
    fprintf('%4d %10g %10.2f %9.2f %7.2f %9.3f   %s\n', k, step_before, errors.tolerance(k), ...
            errors.mismatch(k), errors.offset(k), errors.settling(k), left_over);
end


%% 2) The shortest wait for all steps
% Shorten the wait in small steps; stop at the first one that breaks a condition.
n_min = n_set;
for n = n_set : -0.01 : 1
    errors = errors_per_decision(w, exp(-n), v_os);
    has_tolerance = errors.tolerance > 0;
    keeps_margin  = all(errors.tolerance(has_tolerance) - errors.need(has_tolerance) >= d_margin - 1e-9);
    output_small  = all(errors.settling(~has_tolerance) <= last_err);
    if keeps_margin && output_small
        n_min = n;
    else
        break
    end
end

% Which decision broke it, one small step shorter?
errors = errors_per_decision(w, exp(-(n_min - 0.01)), v_os);
too_little = (errors.tolerance > 0) & (errors.tolerance - errors.need < d_margin - 1e-9);
k_limit = find(too_little, 1);                     % the first decision that ran out
if isempty(k_limit)
    fprintf('\nshortest common wait: %.2f tau (set by the output error of the last decisions)\n', n_min);
else
    fprintf('\nshortest common wait: %.2f tau (set by decision %d, step before it %g LSB)\n', ...
            n_min, k_limit, w(max(k_limit-1, 1)));
end
fprintf('every R_on may be %.2f x larger than at 7.6 tau; every switch %.2f x narrower\n', ...
        n_set/n_min, n_set/n_min);


%% 3) 200 chips at that wait
settle_n = exp(-n_min);
errors   = errors_per_decision(w, settle_n, v_os);
% allowed: last interval + errors without tolerance + one ramp step (0.03 LSB)
allow    = w(end)/2 + max(errors.need(errors.tolerance == 0)) + 0.03;
largest_error = random_chips_on_a_ramp(w, settle_n, v_os, 200, 1);
n_beyond = sum(largest_error > allow);
fprintf('200 chips: largest error %.3f LSB, allowed %.3f LSB, chips beyond: %d\n', ...
        max(largest_error), allow, n_beyond);
if n_beyond <= 1
    disp('CHECK OK: one shorter wait for all converts right')
else
    disp('CHECK FAILED')
end

%% ========================================================================
%  STEP 15 of 21   PROOF 3: MUST THE FIXED ERRORS BE ADDED, OR IS
%                  ROOT-SUM-SQUARE ENOUGH?
%  (old name: step 7e)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 10 ADDS the three fixed errors: need = mismatch + offset +
%    settling. That is strict. Steps 13 and 14 proved the rule with adding.
%    Now we check that adding is not too strict.
%
%  THE QUESTION
%    Random independent errors add in power: sqrt(a^2 + b^2). Errors that
%    can push the same way add as numbers: a + b. Is the gentler
%    root-sum-square rule also safe?
%
%  THE STORY
%    Offset and settling are fixed for a given chip and input, and both can
%    push the same way. So we expect: adding is needed.
%    1. Start at the settling limit of the added rule (as in step 13).
%    2. Make offset and settling grow together by a factor s. Find the
%       largest s each rule accepts.
%    3. Let 200 chips convert at each of those factors. If root-sum-square
%       lets chips fail, the errors must be added.
%
%  HOW WE GOT HERE
%    20 Nov  written together with the rule (step 10).
%     7 Dec  now run on the standard list of step 12.
%
%  THE VALUES THIS STEP USES
%    weights from standard_weights.m (D), v_os 1 mV (A), 200 chips, seed 3.
%
%  WHAT YOU SHOULD SEE
%    The added rule accepts s = 1 (it is at its limit) and no chips fail.
%    Root-sum-square accepts a larger s, and then chips fail.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    The reason step 10 adds the errors.
%  ========================================================================

clear; close all; clc;
zaan_constants;
chosen  = standard_weights();
w       = chosen.weights;
n_chips = 200;


%% 1) Starting point: the settling limit of the added rule
v_start = v_os;
settle_start = 0;
for e = 0 : 0.0005 : 0.2
    errors = errors_per_decision(w, e, v_start);
    has_tolerance = errors.tolerance > 0;
    if all(errors.need(has_tolerance) <= errors.tolerance(has_tolerance))
        settle_start = e;
    else
        break
    end
end


%% 2) The largest factor s each rule accepts
s_added = 0;
s_rss   = 0;
for s = 1 : 0.01 : 4
    errors = errors_per_decision(w, s*settle_start, s*v_start);
    k = errors.tolerance > 0;                      % the decisions with tolerance
    added = errors.need(k);                        % mismatch + offset + settling
    rss   = sqrt(errors.mismatch(k).^2 + errors.offset(k).^2 + errors.settling(k).^2);
    if all(added <= errors.tolerance(k))
        s_added = s;
    end
    if all(rss <= errors.tolerance(k))
        s_rss = s;
    end
end

errors = errors_per_decision(w, settle_start, v_start);
allow  = w(end)/2 + max(errors.need(errors.tolerance == 0));


%% 3) Chips at each accepted factor
fprintf('rule              accepts s   chips failing at that s\n');
rule_names = {'added (step 10)', 'root-sum-square'};
factors    = [s_added, s_rss];
for r = 1 : 2
    s = factors(r);
    largest_error = random_chips_on_a_ramp(w, s*settle_start, s*v_start, n_chips, 3);
    failing = 100 * mean(largest_error > allow + 1e-6);
    fprintf('%-18s %8.2f %14.1f %%\n', rule_names{r}, s, failing);
end
disp('If root-sum-square lets chips fail, the errors must be added, as in step 10.')

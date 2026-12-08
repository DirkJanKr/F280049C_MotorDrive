%% ========================================================================
%  STEP 14 of 21   PROOF 2: IF THE RULE IS BROKEN, DO CHIPS FAIL AS PREDICTED?
%  (old name: step 7d)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 13 showed the rule is ENOUGH: chips that meet it convert right.
%    A good rule must also be CLOSE: when it is broken, chips should start
%    to fail, by about the amount the rule predicts. Otherwise the rule
%    wastes tolerance (and so decisions, and so time).
%
%  THE QUESTION
%    Push the settling error beyond the limit by an excess X. Do chips fail,
%    and is their error about (allowed error) + X, as step 09 predicts?
%
%  THE STORY
%    1. Find the limit (as in step 13) and the decision that sets it: the
%       one with the least margin.
%    2. At that decision the settling error is e x (the step before it).
%       Grow e so that this error grows by X = 0.25, 0.5 and 1 LSB.
%    3. 200 chips for every X: how many fail, and by how much?
%    The mismatch part of the rule is 3 sigma. Most chips have less, so fewer
%    chips fail than the rule says. That is the only slack in the rule.
%
%  HOW WE GOT HERE
%    20 Nov  written together with the rule (step 10).
%     7 Dec  now run on the standard list of step 12.
%     8 Dec  now run on the chosen list of step 12b; the offset is the output
%            offset s_os = 2 LSB (A).
%
%  THE VALUES THIS STEP USES
%    weights from chosen_weights.m (D), output offset s_os 2 LSB (A), 200
%    chips, seed 2.
%
%  WHAT YOU SHOULD SEE
%    A table: per excess the % of chips that fail and the largest error,
%    next to the prediction (allowed + X). The largest error should follow
%    the prediction.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    Confidence that the rule is close, not just safe.
%  ========================================================================

clear; close all; clc;
zaan_constants;
chosen  = chosen_weights();
w       = chosen.weights;
n_chips = 200;


%% 1) The limit, and the decision that sets it
settle_ok = 0;
for e = 0 : 0.0005 : 0.2
    errors = errors_per_decision(w, e, s_os);
    has_tolerance = errors.tolerance > 0;
    if all(errors.need(has_tolerance) <= errors.tolerance(has_tolerance))
        settle_ok = e;
    else
        break
    end
end

errors = errors_per_decision(w, settle_ok, s_os);
has_tolerance = errors.tolerance > 0;
margin = errors.tolerance(has_tolerance) - errors.need(has_tolerance);
[smallest_margin, k_limit] = min(margin);          % the decision with the least margin
% (the decisions with tolerance are the first ones, so k_limit is also its number)
allow = w(end)/2 + max(errors.need(~has_tolerance));
fprintf('weights %s\nlimit %.2f %% unsettled; decision %d sets it (margin %.2f LSB; its step before: %g LSB)\n\n', ...
        num2str(w), settle_ok*100, k_limit, smallest_margin, w(k_limit-1));


%% 2) and 3) Push beyond the limit
fprintf('excess [LSB]   unsettled   chips failing   largest error   predicted largest\n');
for X = [0.25 0.5 1]
    settle_x = settle_ok + X / w(k_limit-1);       % the settling error at decision k_limit grows by X
    largest_error = random_chips_on_a_ramp(w, settle_x, s_os, n_chips, 2);
    failing = 100 * mean(largest_error > allow + 1e-6);   % % of chips beyond the allowed error
    fprintf('%10.2f %10.2f %% %12.1f %% %13.3f %17.3f\n', X, settle_x*100, failing, ...
            max(largest_error), allow + X);
end
disp('The largest error should follow allowed + excess. Fewer than 100 % of the chips fail')
disp('because most chips have less mismatch than the 3 sigma the rule assumes.')

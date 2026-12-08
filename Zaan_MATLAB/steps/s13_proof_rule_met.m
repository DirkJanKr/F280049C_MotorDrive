%% ========================================================================
%  STEP 13 of 21   PROOF 1: IF THE RULE IS MET, DOES EVERY CHIP CONVERT RIGHT?
%  (old name: step 7c)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 10 gave a rule: if the fixed errors of every decision fit inside
%    its tolerance, no code is lost. Step 12 built the weights with that
%    rule. But the rule is our own bookkeeping. A rule is only worth
%    something if real chips obey it. Steps 13, 14 and 15 test it with a
%    Monte Carlo: many chips, each with its own random capacitor errors.
%
%  THE QUESTION
%    Take the settling error as large as the rule still allows. Does every
%    chip then convert right?
%
%  THE STORY
%    1. Make the settling error grow until the rule just holds (the limit).
%    2. Build 200 chips. Each chip gets its own random capacitor errors
%       (sigma from step 08). Each chip converts a slow ramp over the whole
%       range and is read with its OWN real weights (that is what the
%       calibration of step 21 does).
%    3. If the rule is right, no chip is off by more than half the last step
%       (the size of its last interval), plus the small fixed errors of the
%       last decisions, which have no tolerance and pass straight to the output.
%    Two checks:
%      a) the design rule (3 sigma mismatch): almost every chip converts
%         right; 3 sigma means about 1 chip in 700 may have more mismatch
%         than the rule assumed.
%      b) the exact check: for every chip its OWN tolerance, from its own
%         real steps. Every chip whose offset and settling fit inside its own
%         tolerance must convert right. This check has no statistics in it.
%
%  HOW WE GOT HERE
%    20 Nov  written together with the rule (step 10).
%     7 Dec  now run on the standard list of step 12 instead of the old one.
%     8 Dec  now run on the chosen list of step 12b; the offset is the output
%            offset s_os = 2 LSB (A).
%
%  THE VALUES THIS STEP USES
%    weights   chosen_weights.m (step 12b)                  D
%    s_os      output offset 2 LSB                          A
%    200 chips, random seed 1 (same chips every run)        choice
%
%  WHAT YOU SHOULD SEE
%    The limit in % unsettled and in tau (far below 7.6 tau: lots of room).
%    a) no chip beyond the allowed error (or 1 in a few hundred).
%    b) "PROOF OK". A histogram of the largest error per chip, with the
%       allowed error as a red line.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    Confidence that the rule is ENOUGH. Step 14 asks if it is also CLOSE.
%  ========================================================================

clear; close all; clc;
zaan_constants;
chosen  = chosen_weights();
w       = chosen.weights;          % [LSB]
n_chips = 200;


%% 1) The largest settling error the rule allows
% Try a growing settling error; stop at the first one that breaks the rule.
settle_ok = 0;
for e = 0 : 0.0005 : 0.2
    errors = errors_per_decision(w, e, s_os);
    has_tolerance = errors.tolerance > 0;
    if all(errors.need(has_tolerance) <= errors.tolerance(has_tolerance))
        settle_ok = e;              % still fine, remember it
    else
        break                       % broken: stop trying
    end
end

errors = errors_per_decision(w, settle_ok, s_os);
has_tolerance = errors.tolerance > 0;
% Allowed output error: half the last step (the last interval), plus the
% fixed errors of the decisions that have no tolerance.
allow = w(end)/2 + max(errors.need(~has_tolerance));
fprintf('weights %s\nthe rule allows up to %.2f %% unsettled (%.1f tau)\n', ...
        num2str(w), settle_ok*100, -log(settle_ok));


%% 2) 200 chips at that limit
[largest_error, real_weights] = random_chips_on_a_ramp(w, settle_ok, s_os, n_chips, 1);


%% 3a) The design rule
n_beyond = sum(largest_error > allow + 1e-6);
fprintf('a) design rule: largest error %.3f LSB, allowed %.3f LSB, chips beyond: %d of %d\n', ...
        max(largest_error), allow, n_beyond, n_chips);


%% 3b) The exact check: every chip against its own tolerance
meets_own_rule = false(1, n_chips);
allow_own      = zeros(1, n_chips);
for chip = 1 : n_chips
    W     = real_weights(chip, :);                 % this chip's real steps
    t_own = tolerance_per_decision(W);             % this chip's own tolerance
    fixed = errors.offset + errors.settling;       % offset + settling per decision
    meets_own_rule(chip) = all(fixed(has_tolerance) <= t_own(has_tolerance));
    % allowed: its own last interval + the errors without tolerance + one ramp step (0.03 LSB)
    allow_own(chip) = W(end)/2 + max(fixed(~has_tolerance)) + 0.03;
end
wrong = meets_own_rule & (largest_error > allow_own);   % meets its rule AND converts wrong
fprintf('b) exact check: %d chips meet their own rule; of those, %d convert wrong\n', ...
        sum(meets_own_rule), sum(wrong));
if sum(wrong) == 0
    disp('PROOF OK: every chip that meets the rule converts right')
else
    disp('PROOF FAILED')
end


%% 4) The picture
figure; hist(largest_error, 30); grid on; hold on;
plot([allow allow], ylim, 'r--');
xlabel('largest error of a chip [LSB]'); ylabel('chips');
title('Rule met: every chip stays within the allowed error');

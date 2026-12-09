%% ========================================================================
%  STEP 12 of 21   THE WEIGHTS: BINARY STEPS PLUS TWO REDUNDANT STEPS
%  (old name: step 7b)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 08: binary alone loses codes. Step 09: redundancy repairs a
%    mistake up to the tolerance. Step 10: how big the mistakes are (the
%    need). Step 11: 12 decisions fit in 25 ns. Now we choose the steps.
%
%  THE QUESTION
%    Which weight list do we use, built the standard way, with every step
%    settling 7.6 tau? Does it fit in the decisions of step 11?
%
%  HOW WE GOT HERE
%    20 Nov  first idea: design the weights backwards from the need.
%    23 Nov  a search built the list step by step at 3.7 tau, with a 2 %
%            gain margin and 0.2 LSB per decision:
%                200 160 80 40 16 16 8 4 2 1 1
%            It became w_design (still the workbench default; parked file
%            parked/p2_weights_by_search.m shows the search).
%    23 Nov  a different wait per step (parked file parked/p1_wait_per_step.m).
%     7 Dec  you: no optimised lists and no wait per step. Start from the
%            standard simple model: binary steps plus redundant steps, every
%            step 7.6 tau. Guo 2024 does the same: binary-scaled capacitors
%            plus one redundant bit (p. 2607).
%     8 Dec  the reach check counted only the offset at decision 1. The
%            whole output offset s counts (Rabuske eq. 4.63): it shifts the
%            whole range. The list stays the same, but it copes with about
%            half the offset we thought. Step 12b builds the list we use.
%
%  THE RULE (four parts)
%    1. Binary. Steps 256, 128, ... down to one unit capacitor (one unit
%       moves lsb_per_unit LSB, step 06). Binary alone has no tolerance:
%       every error ends up in the output (step 08).
%    2. Redundant step 1 comes with the halving: one unit is halved down to
%       1 LSB, then one more 1 LSB step is added (halving_tail.m; 8 LSB per
%       unit gives 4 2 1 1). The second 1 LSB step
%       gives every decision above it 1 LSB of tolerance: enough for the
%       small errors at the bottom.
%    3. Redundant step 2: one binary step used twice. Every decision before
%       the pair gets that step's size as extra tolerance. We take the
%       smallest power of two that covers the largest need of step 10
%       (mismatch + offset + settling) plus d_margin. The largest need is at
%       decision 1.
%    4. Every step settles n_set = 7.6 tau, so settling uses almost nothing.
%    Checks: every decision with tolerance keeps d_margin; the steps reach
%    beyond full scale by more than the mismatch of decision 1 plus the
%    whole output offset s; no more than N_dec decisions (step 11). Nothing
%    is searched or optimised.
%    The tolerance that is left over is step 17.
%
%  HAND CHECK (do this on paper, public stand-ins: 8 LSB per unit)
%    Binary: 256 + 128 + 64 + 32 + 16 + 8 + 4 + 2 + 1 = 511; the last step
%    once more (the last interval): 512 = full scale, nothing to spare.
%    With the second 1 LSB step: 513. With 2 used twice: 515, so 3 LSB beyond
%    full scale, and every decision before the pair has 2 + 1 = 3 LSB tolerance.
%
%  THE VALUES THIS STEP USES
%    lsb_per_unit   from C_u, C_M and alpha (step 06)           D
%    A_C            worst case (local), stand-in (public)        D / A
%    s_os 2 LSB (output offset), d_margin 0.2 LSB, n_set 7.6 tau  A, A, U
%    N_dec 12                                                    D, U (step 11)
%
%  WHAT YOU SHOULD SEE
%    Local: your list is in local_run.txt (not NDA since 9 Dec).
%    Public (8 LSB per unit): 256 128 64 32 16 8 4 2 2 1 1, 12 decisions.
%    CHECK OK twice: the list fits, and standard_weights.m gives the same.
%    The largest output offset it copes with (public: about 2.7 LSB).
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    The standard list, the reference for step 12b. standard_weights.m does
%    exactly what this step does (the second check below). The later steps
%    use the list of step 12b (chosen_weights.m).
%  ========================================================================

clear; close all; clc;
zaan_constants;


%% 1) Values
Q_LSB        = N_ch * C_M * V_FS / 2^N_bits;
V_REF        = alpha * V_FS / 2;
lsb_per_unit = 2 * C_u * V_REF / Q_LSB;         % LSB moved by one unit capacitor
settle_left  = exp(-n_set);                     % every step settles 7.6 tau
fprintf('unit %.1f fF = %.2f LSB, spread %.2f %%; output offset %.1f LSB; every step %.1f tau\n', ...
        C_u*1e15, lsb_per_unit, 100*A_C/sqrt(C_u*1e15), s_os, n_set);


%% 2) Part 1 and 2 of the rule: binary, then the halving tail
binary = [];
step   = 2^(N_bits - 2);                        % the largest step: 256 LSB
while step >= lsb_per_unit
    binary = [binary, step];                    % add this step to the list
    step   = step / 2;
end
tail       = halving_tail(lsb_per_unit);        % e.g. [2 1 1]: ends with the redundant 1
first_list = [binary, tail];

first = errors_per_decision(first_list, settle_left, s_os);
[largest_need, at_decision] = max(first.need);  % the largest need, and where
fprintf('binary + halving tail: %s (%d decisions)\n', num2str(first_list), numel(first_list) + 1);
fprintf('largest need (step 10): %.2f LSB at decision %d, + d_margin %.1f\n', largest_need, at_decision, d_margin);


%% 3) Part 3 of the rule: the repeated binary step
% The smallest power of two that is at least the largest need + the margin.
% log2 asks "2 to the power what?", ceil rounds that up to a whole number.
repeated_step = 2^ceil(log2(largest_need + d_margin));
w = sort([first_list, repeated_step], 'descend');   % put it in, keep the list largest first
fprintf('repeated step: %g LSB\nlist: %s (%d decisions; step 11 allows %d)\n', ...
        repeated_step, num2str(w), numel(w) + 1, N_dec);


%% 4) The checks
errors = errors_per_decision(w, settle_left, s_os);
reach  = errors.reach;                          % sum of the steps + the last once more [LSB]
needed_reach = errors.reach_needed;             % 512 + mismatch at decision 1 + |s|
fprintf('reach %g LSB >= %.1f (512 + mismatch %.2f at decision 1 + output offset %.1f)\n', ...
        reach, needed_reach, errors.mismatch(1), abs(s_os));

% Every decision that has tolerance must keep at least d_margin free.
all_keep_margin = true;
for k = 1 : numel(errors.tolerance)
    if errors.tolerance(k) > 0
        if errors.tolerance(k) - errors.need(k) < d_margin - 1e-9
            all_keep_margin = false;
        end
    end
end

fits_in_time  = numel(w) + 1 <= N_dec;
reaches_range = reach >= needed_reach;
if fits_in_time && reaches_range && all_keep_margin
    disp('CHECK OK: fits, reaches full scale, every decision keeps its margin')
else
    disp('CHECK FAILED')
end


%% 5) Check: the function that the later steps call gives the same list
from_function = standard_weights();
if isequal(from_function.weights, w)
    disp('CHECK OK: standard_weights.m gives the same list (steps 12b, 16 and 18 use it)')
else
    disp('CHECK FAILED: standard_weights.m gives a different list')
end
fprintf('(w_design in the constants, used only by the workbench now: %s)\n', num2str(w_design));


%% 6) How much offset does this list take? (step 12b builds a list for more)
[s_max, limited_by] = largest_output_offset(w, settle_left);
fprintf('largest output offset it copes with: %.2f LSB (limited by %s)\n', s_max, limited_by);

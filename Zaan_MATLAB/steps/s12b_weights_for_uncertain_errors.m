%% ========================================================================
%  STEP 12b of 21   THE WEIGHTS FOR THE ERRORS WE DO NOT KNOW YET
%  (new, 8 Dec)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 12 built the standard list: binary plus two redundant steps. It
%    covers the mismatch, but leaves little room for the comparator offset,
%    whose value nobody knows before silicon. This step builds the list that
%    leaves the most room for it. The later steps use this list.
%
%  THE QUESTION
%    With the same number of decisions, which list copes with the largest
%    comparator offset, while every step still settles 7.6 tau?
%
%  THE STORY (cause and effect)
%    1. The number of decisions is fixed by time (step 11). So redundancy is
%       a fixed budget: a decision gets more tolerance only when the steps
%       below it are made larger, and then the steps reach further.
%    2. Two kinds of error use that budget.
%       Certain: capacitor mismatch at the worst-case coefficient, 3 sigma
%       (step 08). It must be covered at every decision: the floor.
%       Not known yet: the comparator offset left after calibration, and the
%       settling. Both can be tuned after tape-out (the calibration, a
%       trimmable delay for the window); the weights cannot. So the weights
%       must carry the buffer.
%    3. The offset as output offset s [LSB]. The comparator adds its offset
%       voltage v_os to the node voltage. As charge that is v_os C_node, and
%       the node grows from C_TH to C_end (step 06). The part all decisions
%       share shifts the whole output by s = v_os C_end / Q_LSB (Rabuske
%       eq. 4.63). That costs twice:
%         a) the range: the steps must reach 512 + mismatch + |s|;
%         b) every decision: the part left at decision k,
%            e_k = s (C_end - C_node,k) / C_end, must fit in its tolerance
%            (about half of s at decision 1).
%       Papers give s, not v_os: Chen 2018 measured about 6 LSB before his
%       background calibration and -1 LSB after it (p. 123). We take
%       s_os = 2 LSB (A): twice his calibrated value.
%    4. So the best list is the one with the largest offset buffer.
%       chosen_weights.m finds it (its header explains the five moves):
%       build up from the bottom, every step as large as all decisions allow,
%       find the largest offset by bisection, then make the top steps as
%       small as that offset allows. Lists are compared by the comparator's
%       offset voltage: a larger CDAC turns the same voltage into more LSB.
%    5. Settling gets what is left. At decision k the room is
%           room_k = t_k - mismatch_k - |offset_k| - d_margin
%       and the step before settles to e^(-n) w(k-1), so the shortest wait
%       there is n_k = ln(w(k-1) / room_k). One wait for all steps (the
%       simple model): the largest n_k. Step 17 spends it.
%
%  HOW WE GOT HERE
%    23 Nov  a search built a list for settling at 3.7 tau (parked, p2).
%     7 Dec  you: standard simple model first (step 12).
%     8 Dec  the range check of step 12 counted only the offset at decision
%            1, not the whole shift s. Fixed: the standard list copes with
%            about half the offset we thought.
%     8 Dec  you: the offset value is unknown, so give it a buffer; write it
%            as output offset in LSB; use the search list.
%
%  HAND CHECK (do this on paper, public stand-ins: 8 LSB per unit)
%    The run prints the public list 168 160 96 48 24 16 8 4 2 1 1.
%    Sum 528, plus the last step once more: reach 529 LSB.
%    Tolerance t_k = later steps + last step - own step:
%      t_1 = 360 + 1 - 168 = 193;  t_2 = 200 + 1 - 160 = 41;
%      t_3 = 104 + 1 - 96 = 9;     t_6 = 16 + 1 - 16 = 1.
%    Range: 512 + mismatch 0.34 + s 13.2 = 525.5 <= 529.
%
%  THE VALUES THIS STEP USES
%    lsb_per_unit   from C_u, C_M and alpha (step 06)              D
%    A_C            worst case (local), stand-in (public)          D / A
%    s_os           2 LSB output offset after calibration          A
%    s_os_raw       6 LSB output offset before calibration         S (Chen 2018 p. 123, his design)
%    d_margin 0.2 LSB, last_err 0.1 LSB                            A, A
%    n_set 7.6 tau, N_dec 12                                       U, D/U
%    100 chips, random seed 11                                     choice
%
%  WHAT YOU SHOULD SEE
%    Local: the list and its numbers are in local_run.txt (not NDA since 9 Dec).
%    Public: 168 160 96 48 24 16 8 4 2 1 1, buffer about 13 LSB (6.2 mV)
%    against 2.7 LSB (1.3 mV) for the standard list; 1.5 % more CDAC
%    capacitance (whole unit capacitors). The table shows which decision limits the offset and the
%    shortest wait per decision. CHECK OK three times.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    The weight list. Every later step gets it from chosen_weights.m.
%    It is a MATLAB estimate, not yet trusted, and not proven to be the best
%    list: the search is greedy. It is reliable at 7.6 tau; with much shorter
%    settling it can miss lists.
%  ========================================================================

clear; close all; clc;
zaan_constants;


%% 1) Values
values      = design_values();
settle_left = exp(-n_set);                       % every step settles 7.6 tau
fprintf('unit %.1f fF = %.2f LSB, spread %.2f %%; every step %.1f tau\n', ...
        C_u*1e15, values.lsb_per_unit, 100*values.sigma_unit, n_set);
fprintf('output offset: %.1f LSB after calibration (A), %.1f LSB before (Chen p. 123)\n\n', s_os, s_os_raw);


%% 2) The standard list (step 12): how much offset does it take?
standard = standard_weights();
w_std    = standard.weights;
[s_std, why_std] = largest_output_offset(w_std, settle_left, values);
e_std    = errors_per_decision(w_std, 0, 0, values);
mV_std   = 1e3 * s_std * values.Q_LSB / e_std.node_capacitance(end);
fprintf('standard list %s\n  copes with %.2f LSB = %.2f mV comparator offset (limited by %s)\n', ...
        num2str(w_std), s_std, mV_std, why_std);


%% 3) The chosen list: the largest offset buffer (chosen_weights.m)
chosen = chosen_weights();
w      = chosen.weights;
fprintf('chosen list   %s (%d decisions)\n  copes with %.2f LSB = %.2f mV comparator offset (limited by %s)\n', ...
        num2str(w), numel(w) + 1, chosen.largest_offset, chosen.largest_offset_mV, chosen.limited_by);
% CDAC capacitance: whole unit capacitors (a halving step still uses one unit)
units_std = sum(max(w_std / values.lsb_per_unit, 1));
units     = sum(max(w     / values.lsb_per_unit, 1));
fprintf('  CDAC capacitance %+.1f %% against the standard list\n\n', 100 * (units / units_std - 1));


%% 4) Per decision at the design offset s_os
errors = errors_per_decision(w, settle_left, s_os, values);
C_end  = errors.node_capacitance(end);
fprintf(' dec  step   tol  mismatch  offset  settling  spare  s allowed  shortest wait\n');
fprintf('      before                                          here [LSB]  here [tau]\n');
n_k = zeros(1, numel(errors.tolerance));
for k = 1 : numel(errors.tolerance)
    t        = errors.tolerance(k);
    share    = (C_end - errors.node_capacitance(k)) / C_end;     % part of s left at decision k
    if t > 0
        spare = t - errors.need(k) - values.d_margin;
        room  = t - errors.mismatch(k) - abs(errors.offset(k)) - values.d_margin;   % for settling
        s_here = (t - errors.mismatch(k) - errors.settling(k) - values.d_margin) / share;
    else
        spare = values.last_err - abs(errors.offset(k)) - errors.settling(k);
        room  = values.last_err - abs(errors.offset(k));
        s_here = (values.last_err - errors.settling(k)) / max(share, eps);
    end
    if k > 1
        step_before = w(k-1);
        n_k(k) = log(step_before / room);
        wait_text = sprintf('%8.2f', n_k(k));
    else
        step_before = NaN;
        wait_text = '       -';
    end
    fprintf('%4d %5g %6g %8.2f %7.2f %9.3f %6.2f %9.1f   %s\n', k, step_before, t, ...
            errors.mismatch(k), errors.offset(k), errors.settling(k), spare, min(s_here, 999), wait_text);
end
[n_common, k_common] = max(n_k);
fprintf('the range allows s up to %.1f LSB (reach %g - 512 - mismatch %.2f at decision 1)\n', ...
        errors.reach - values.full_scale - errors.mismatch(1), errors.reach, errors.mismatch(1));
fprintf('one wait for all steps at s_os: %.2f tau, set by decision %d (step 17 spends it)\n\n', ...
        n_common, k_common);


%% 5) Chen's numbers: which list copes?
fprintf('output offset            standard list   chosen list\n');
answer = {'NO', 'copes'};                        % answer{1 + true} = 'copes'
cases = [s_os, -1, s_os_raw];
names = {'s_os (A)', 'Chen after cal. (S)', 'Chen before cal. (S)'};
for i = 1 : numel(cases)
    fprintf('%-22s %6.1f LSB:  %-13s %s\n', names{i}, cases(i), ...
            answer{1 + list_carries(w_std, settle_left, cases(i), values)}, ...
            answer{1 + list_carries(w, settle_left, cases(i), values)});
end
disp('(Chen''s LSB is an LSB of his design, so his numbers are a guide, not our value.)')


%% 6) Many chips: does the buffer hold?
fprintf('\n                                   largest error  allowed  chips beyond\n');
runs  = {w_std, s_os_raw; w, s_os_raw; w, chosen.largest_offset};
names = {'standard list, s = Chen raw', 'chosen list, s = Chen raw', 'chosen list, s = its limit'};
beyond = zeros(1, 3);
for i = 1 : 3
    wi = runs{i, 1};  si = runs{i, 2};
    e  = errors_per_decision(wi, settle_left, si, values);
    allow = wi(end)/2 + max(e.need(e.tolerance == 0)) + 0.03;   % + one ramp step
    largest_error = random_chips_on_a_ramp(wi, settle_left, si, 100, 11);
    beyond(i) = sum(largest_error > allow);
    fprintf('%-30s %4.1f LSB %8.2f %9.2f %8d of 100\n', names{i}, si, max(largest_error), allow, beyond(i));
end


%% 7) The checks
[carries, why] = list_carries(w, settle_left, s_os, values);
if numel(w) + 1 == N_dec && carries
    disp('CHECK OK: the chosen list has N_dec decisions and copes with s_os')
else
    fprintf('CHECK FAILED: %s\n', why);
end
if chosen.largest_offset_mV > mV_std
    disp('CHECK OK: it copes with a larger comparator offset than the standard list')
else
    disp('CHECK FAILED: no larger offset buffer than the standard list')
end
if beyond(3) <= 1
    disp('CHECK OK: chips at the offset limit convert right')
else
    disp('CHECK FAILED: chips at the offset limit go wrong')
end


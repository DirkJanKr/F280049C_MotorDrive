%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%  STEP 9b: THE REDUNDANCY LEFT AT 7.6 TAU, AND ONE SHORTER WAIT FOR ALL  %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% QUESTION
% With every step at 7.6 tau, how much tolerance is left at each decision
% after mismatch, offset and settling? If all steps waited the same shorter
% time, how short could it be, and how much larger may every R_on become?
%
% ANSWER
% Run it. With the real (local) values the numbers are in local_run.txt.
%
% THE STORY
% 1. Left over = tolerance - (mismatch + offset + settling), per decision
%    (steps 6 and 7a). At 7.6 tau settling is 1/2048 of the step before.
% 2. One wait for all steps: n tau, so the settling part at decision k is
%    e^(-n) times the step before it. Shorten n until one decision keeps only
%    d_margin. That decision sets the wait for every step.
% 3. The last two decisions have no tolerance: their settling error goes to
%    the output and must stay below last_err (A).
% 4. Same window, fewer tau: tau = window / n, so every R_on may grow by
%    7.6 / n, and every switch may be 7.6 / n times narrower.
% 5. The leftover can be spent once: on settling (here), or on offset
%    (step 7f) or noise. This step only shows the settling option.
%
% HAND CHECK (do this on paper)
% A decision with tolerance 1 LSB, mismatch 0.5, offset 0.05, margin 0.2
% leaves 0.25 LSB for settling. The step before it is 12 LSB:
% e^(-n) x 12 <= 0.25  ->  n >= ln(48) = 3.9 tau.  7.6 / 3.9 = 1.95.
%
% WHAT THE CODE DOES
%   1) the leftover per decision at 7.6 tau   2) the shortest common wait
%   3) 200 chips at that wait

clear; close all; clc;
zaan_constants;
w = w_design;

%% -----------------------------
% 1) Left over at 7.6 tau
% -----------------------------
[t, mis, off, setl, need] = fixed_errors(w, exp(-n_set), v_os);
fprintf('w_design %s, every step %.1f tau, offset %.2f mV\n\n', num2str(w), n_set, v_os*1e3);
fprintf(' dec  step before  tolerance  mismatch  offset  settling  left over [LSB]\n');
for k = 1:numel(t)
    sb = NaN;  if k > 1, sb = w(k-1); end
    if t(k) > 0, lo = sprintf('%8.2f', t(k) - need(k)); else, lo = '    none (to the output)'; end
    fprintf('%4d %10g %10.2f %9.2f %7.2f %9.3f   %s\n', k, sb, t(k), mis(k), off(k), setl(k), lo);
end

%% -----------------------------
% 2) The shortest wait for all steps
% -----------------------------
n_min = n_set;
for n = n_set : -0.01 : 1
    [t, ~, ~, setl, need] = fixed_errors(w, exp(-n), v_os);
    ok = all(t(t > 0) - need(t > 0) >= d_margin - 1e-9) && all(setl(t == 0) <= last_err);
    if ok, n_min = n; else, break, end
end
[t, ~, ~, ~, need] = fixed_errors(w, exp(-(n_min - 0.01)), v_os);
k_lim = find(t > 0 & t - need < d_margin - 1e-9, 1);
fprintf('\nshortest common wait: %.2f tau (set by decision %d, step before it %g LSB)\n', n_min, k_lim, w(max(k_lim-1,1)));
fprintf('every R_on may be %.2f x larger than at 7.6 tau; every switch %.2f x narrower\n', n_set/n_min, n_set/n_min);

%% -----------------------------
% 3) 200 chips at that wait
% -----------------------------
eps_n = exp(-n_min);
[t, ~, ~, ~, need] = fixed_errors(w, eps_n, v_os);
allow = w(end)/2 + max(need(t == 0)) + 0.03;       % last interval + errors without tolerance + ramp step
err = chip_errors(w, eps_n, v_os, 200, 1);
fprintf('200 chips: largest error %.3f LSB, allowed %.3f LSB, chips beyond: %d\n', max(err), allow, sum(err > allow));
if sum(err > allow) <= 1, disp('CHECK OK: one shorter wait for all converts right'), else, disp('CHECK FAILED'), end


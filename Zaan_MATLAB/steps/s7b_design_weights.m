%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   STEP 7b: THE WEIGHTS: BINARY STEPS PLUS TWO REDUNDANT STEPS           %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% QUESTION
% Which weight list do we use, built the standard way: binary steps plus
% redundant steps, every step settling 7.6 tau? Does it fit in N_dec decisions?
%
% ANSWER
% Run it. With the real (local) values the numbers are in local_run.txt.
%
% THE STORY
% 1. Binary. Steps 256, 128, ... down to one unit (one unit moves
%    lsb_u = 2 C_u V_REF / Q_LSB LSB). Steps below one unit come from
%    halving one unit (halving_tail.m). Binary has no tolerance: every
%    error ends up in the output, and mismatch gives missing codes (step 5).
% 2. Redundant step 1 comes free with the halving: one unit halved twice
%    gives 2, 1 and 1 LSB. The second 1 LSB step gives every decision above
%    it 1 LSB of tolerance (step 6): enough for the small errors at the bottom.
% 3. Redundant step 2: one binary step used twice. Every decision before the
%    pair gets that step's size as extra tolerance. We take the smallest
%    binary step that covers the largest need of step 7a (mismatch + offset
%    + settling + d_margin, largest at decision 1). Guo 2024 uses the same
%    idea: binary-scaled capacitors plus one redundant bit (p. 2607).
% 4. Every step settles 7.6 tau (zaan_constants: n_set), so settling uses
%    almost no tolerance.
% 5. Checks: every decision with tolerance keeps d_margin; the steps reach
%    beyond full scale by more than the errors of decision 1; no more than
%    N_dec decisions (step T).
% No search over lists: nothing is optimised. The tolerance left over is step 9b.
%
% HAND CHECK (do this on paper, 4 LSB per unit)
% Binary: 256 + 128 + 64 + 32 + 16 + 8 + 4 + 2 + 1 = 511; the last step once
% more (the last interval): 512 = full scale, nothing to spare.
% With the second 1 LSB step: 513. With 8 used twice: 521, so 9 LSB beyond
% full scale, and every decision before the pair has 8 + 1 = 9 LSB tolerance.
%
% WHAT THE CODE DOES
%   1) values   2) binary plus the halving tail, and its needs
%   3) the repeated step, the list, and the checks

clear; close all; clc;
zaan_constants;

%% -----------------------------
% 1) Values
% -----------------------------
Q_LSB = N_ch * C_M * V_FS / 2^N_bits;
V_REF = alpha * V_FS / 2;
lsb_u = 2 * C_u * V_REF / Q_LSB;                 % LSB per unit capacitor
tail  = halving_tail(lsb_u);
eps_s = exp(-n_set);                             % every step settles n_set tau
fprintf('unit %.1f fF = %.2f LSB, spread %.2f %%; offset %.2f mV; every step %.1f tau\n', ...
        C_u*1e15, lsb_u, 100*A_C/sqrt(C_u*1e15), v_os*1e3, n_set);

%% -----------------------------
% 2) Binary plus the halving tail
% -----------------------------
w0 = [2.^(N_bits-2 : -1 : log2(lsb_u)), tail];   % ends with 1 1: redundant step 1
[~, ~, ~, ~, need0] = fixed_errors(w0, eps_s, v_os);
fprintf('binary + halving tail: %s (%d decisions)\n', num2str(w0), numel(w0) + 1);
fprintf('largest need (step 7a): %.2f LSB at decision %d, + d_margin %.1f\n', max(need0), find(need0 == max(need0), 1), d_margin);

%% -----------------------------
% 3) Redundant step 2, the list, the checks
% -----------------------------
r = 2^ceil(log2(max(need0) + d_margin));         % smallest binary step that covers it
w = sort([w0, r], 'descend');
[t, mis, off, ~, need] = fixed_errors(w, eps_s, v_os);
reach = sum(w) + w(end);                         % how far the steps reach [LSB]
fprintf('repeated step: %g LSB\nlist: %s (%d decisions; step T allows %d)\n', r, num2str(w), numel(w) + 1, N_dec);
fprintf('reach %g LSB >= %.1f (512 + mismatch %.2f + offset %.2f at decision 1)\n', reach, 512 + mis(1) + off(1), mis(1), off(1));
ok = numel(w) + 1 <= N_dec && reach >= 512 + mis(1) + off(1) && all(t(t > 0) - need(t > 0) >= d_margin - 1e-9);
if ok, disp('CHECK OK: fits, reaches full scale, every decision keeps its margin'), else, disp('CHECK FAILED'), end
if ~isequal(w, w_design)
    fprintf('w_design in the constants is %s: put  w_design = [%s];  in zaan_local.m and run again\n', ...
            num2str(w_design), num2str(w));
end

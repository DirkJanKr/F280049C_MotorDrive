%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   STEP 7b: THE WEIGHTS FOR THE SIMPLE MODEL: EVERY STEP SETTLES 7.6 TAU  %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% QUESTION
% Every step settles 7.6 time constants (the simple model). Which weight
% list absorbs the mismatch and the offset, and how many decisions does it
% take? Does that fit in the decisions step T allows?
%
% ANSWER
% Run it. With the real (local) values the numbers are in local_run.txt.
%
% THE STORY
% 1. Settling. After n time constants e^(-n) of a step is still missing.
%    The simple model gives every step 7.6 tau: then even a full-scale step
%    is within 1/2 LSB, because e^(-7.6) x 2^10 = 1/2 (7.6 = ln 2^11).
%    So settling uses almost none of the tolerance.
% 2. Redundancy gives every decision a tolerance (step 6). Mismatch and
%    offset must fit in it (step 7a), with d_margin left free.
% 3. Building the list (build_weights.m): backwards from the small steps,
%    each step as large as the decisions after it allow, in whole units.
%    One unit moves lsb_u = 2 C_u V_REF / Q_LSB LSB. Steps below one unit come
%    from halving one unit (halving_tail.m: 4 LSB per unit -> 2 1 1).
% 4. The list may not need more decisions than step T allows (N_dec).
%    The tolerance it leaves over is step 9b.
%
% HAND CHECK (do this on paper, with the printed list)
% The steps must reach full scale with 2 % to spare, plus the errors of
% decision 1:  sum(w) + last step >= 512 x 1.02 + mismatch + offset (step 7a, row 1).
% Binary: 256 + 128 + ... + 1 + 1 = 512. Nothing to spare: no tolerance.
%
% WHAT THE CODE DOES
%   1) values   2) the list for 7.6 tau   3) check against N_dec

clear; close all; clc;
zaan_constants;

%% -----------------------------
% 1) Values
% -----------------------------
Q_LSB = N_ch * C_M * V_FS / 2^N_bits;
V_REF = alpha * V_FS / 2;
lsb_u = 2 * C_u * V_REF / Q_LSB;                 % LSB per unit capacitor
tail  = halving_tail(lsb_u);
fprintf('unit %.1f fF = %.2f LSB, spread %.2f %%; tail %s; offset %.2f mV; every step %.1f tau\n', ...
        C_u*1e15, lsb_u, 100*A_C/sqrt(C_u*1e15), num2str(tail), v_os*1e3, n_set);

%% -----------------------------
% 2) The list
% -----------------------------
w = build_weights(n_set, v_os, tail, false, g_margin, d_margin);
[t, mis, off] = fixed_errors(w, exp(-n_set), v_os);
fprintf('list: %s\n', num2str(w));
fprintf('decisions: %d (step T allows %d)\n', numel(w) + 1, N_dec);
fprintf('hand check: sum + last step = %g LSB >= %.1f (512 x %.2f + %.2f + %.2f)\n', ...
        sum(w) + w(end), 512*(1+g_margin) + mis(1) + off(1), 1+g_margin, mis(1), off(1));

%% -----------------------------
% 3) Check
% -----------------------------
if numel(w) + 1 <= N_dec && sum(w) + w(end) >= 512*(1+g_margin) + mis(1) + off(1)
    fprintf('CHECK OK: fits in %d decisions\n', N_dec);
else
    disp('CHECK FAILED: more decisions than step T allows, or not enough range');
end
if ~isequal(w, w_design)
    fprintf('w_design in the constants is %s: put  w_design = [%s];  in zaan_local.m and run again\n', ...
            num2str(w_design), num2str(w));
end

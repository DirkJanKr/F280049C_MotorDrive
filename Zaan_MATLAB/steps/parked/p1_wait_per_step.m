%% ========================================================================
%  PARKED 1   A WAIT PER STEP (23 Nov)
%  (old name: step 7b2)
%  ========================================================================
%
%  WHY THIS IS PARKED
%    7 Dec, you: start from the standard simple model, every step 7.6 tau,
%    one wait for all (steps 12 and 16). A wait per step is a non-standard
%    part; it comes back only if you decide so. It is kept here because it
%    shows what the redundancy could buy: much shorter waits after the big
%    early steps.
%
%  HOW TO RUN
%    From the steps folder:  cd parked; p1_wait_per_step
%    It uses the old helpers in this folder (fixed_errors.m, chip_errors.m,
%    cs_sar.m, step_waits.m); they do the same as the new ones in steps/.
%    It now runs on the standard list of step 12 (on 23 Nov it ran on the
%    old list 200 160 80 40 16 16 8 4 2 1 1).
%  ========================================================================
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   STEP 7b2: A WAIT PER STEP, AND THE SWITCH EVERY STEP NEEDS AT SS      %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% QUESTION
% How many time constants must each step of w_design settle, what time
% constant does that allow inside the window of step T, and how low must
% the on-resistance of each step's switch be at the slow corner?
%
% ANSWER
% Run it. With the real (local) values the numbers are in local_run.txt.
%
% THE STORY
% 1. Same window, different needs. Every step settles inside the same window
%    (step T: t2 + t3 + t4 - t5). How many time constants it needs differs:
%    the unsettled part eps w_k = w_k e^(-n) must fit in the room the next
%    decision has left:
%        room = t - mismatch - offset - margin           (step 7a)
%        w_k e^(-n) <= room   ->   n = ln(w_k / room)
% 2. The big early steps are followed by decisions with a large tolerance:
%    they may go after 1 to 3 tau. The binary bottom has almost no room.
%    The last two decisions have no tolerance; their settling error goes to
%    the output: we allow last_err. No wait is shorter than min_wait.
% 3. From wait to switch. Step k may have  tau_k = window / n_k.
%    The step capacitor C_k is connected between the two nodes through one
%    switch on each plate, so tau = 2 R C_k C_n / (C_k + C_n), with C_n the
%    node before the step (A, as the workbench timing page):
%        R_k <= tau_k (C_k + C_n) / (2 C_k C_n)
%    The switch width is proportional to 1 / R_k. Cadence gives R_on x W of
%    one switch at ss; then W_k follows.
% 4. Not in this step: the 16 read switches stay connected and are in the
%    path of every step too (for later).
%
% HAND CHECK (do this on paper)
% A step of 16 LSB whose next decision has 0.5 LSB of room: n = ln(16/0.5) = 3.5 tau.
% With a window of 350 ps: tau = 100 ps. If C_k = 70 fF and C_n = 5 pF:
% R <= 100 ps x 5.07 pF / (2 x 70 fF x 5 pF) = 0.72 kOhm.
%
% WHAT THE CODE DOES
%   1) values   2) the wait after every step (step_waits.m)
%   3) tau and the largest R_on per step at ss   4) 200 chips with these waits

clear; close all; clc;
addpath('..');                % the constants and standard_weights.m are one folder up
zaan_constants;

%% -----------------------------
% 1) Values
% -----------------------------
chosen = standard_weights();
w     = chosen.weights;  n = numel(w);
Q_LSB = N_ch * C_M * V_FS / 2^N_bits;
V_REF = alpha * V_FS / 2;
lsb_u = 2 * C_u * V_REF / Q_LSB;
window = t2_ss + t3_cmp*k_slow + t4_ss - t5_ss;   % step T [s]

%% -----------------------------
% 2) The wait after every step
% -----------------------------
[n_wait, room] = step_waits(w, v_os, d_margin, last_err, min_wait);

%% -----------------------------
% 3) tau and R_on per step at ss
% -----------------------------
units = max(w / lsb_u, 1);                         % halving steps: one unit
C_k   = units * C_u;                               % capacitor of every step [F]
C_n   = N_ch*C_M + [0, cumsum(2 * C_k)];           % node before every step [F]
C_n   = C_n(1:n);
tau_k = window ./ n_wait;                          % [s]
R_k   = tau_k .* (C_k + C_n) ./ (2 * C_k .* C_n);  % largest on-resistance [Ohm]
fprintf('weights %s, window at ss %.0f ps, offset %.2f mV\n\n', num2str(w), window*1e12, v_os*1e3);
fprintf(' step [LSB]  units  room [LSB]  wait [tau]  tau [ps]  R_on max [Ohm]  width (rel.)\n');
for k = 1:n
    fprintf('%10g %6.2f %10.2f %10.2f %9.0f %14.0f %12.2f\n', w(k), units(k), room(k), n_wait(k), tau_k(k)*1e12, R_k(k), max(R_k)/R_k(k));
end
fprintf('settling waits in total %.1f tau; longest %.1f tau (binary: 7.6 for every step)\n', sum(n_wait), max(n_wait));
fprintf('width (rel.) = 1 for the step with the most relaxed switch\n');

%% -----------------------------
% 4) 200 chips with these waits (the proof of step 7c, now with one eps per step)
% -----------------------------
eps_k = exp(-n_wait);
[t, ~, ~, ~, need] = fixed_errors(w, eps_k, v_os);
allow = w(end)/2 + max(need(t == 0)) + 0.03;       % last interval + errors without tolerance + ramp step
err = chip_errors(w, eps_k, v_os, 200, 1);
fprintf('\nevery decision keeps its margin: %d (smallest margin %.2f LSB)\n', ...
        all(t(t > 0) - need(t > 0) >= d_margin - 1e-9), min(t(t > 0) - need(t > 0)));
fprintf('200 chips: largest error %.3f LSB, allowed %.3f LSB, chips beyond: %d\n', max(err), allow, sum(err > allow));
if sum(err > allow) <= 1, disp('CHECK OK: a wait per step converts right'), else, disp('CHECK FAILED'), end

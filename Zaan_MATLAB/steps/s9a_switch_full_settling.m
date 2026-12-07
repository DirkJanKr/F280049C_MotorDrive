%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   STEP 9a: THE SWITCH OF EVERY STEP WHEN EVERY STEP SETTLES 7.6 TAU     %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% QUESTION
% Every step settles 7.6 time constants inside the window of step T. How low
% must the on-resistance of each step's switch be at the slow corner, for
% plain binary and for w_design?
%
% ANSWER
% Run it. With the real (local) values the numbers are in local_run.txt.
%
% THE STORY
% 1. One time constant for all. Every step settles in the same window
%    (step T: t2 + t3 + t4 - t5) and needs 7.6 tau (step 7b), so
%        tau = window / 7.6                      the same for every step
% 2. What the switch sees. Step capacitor C_k is joined between the nodes P
%    and N with one switch on each plate: one loop with 2R in it. In that
%    loop C_k is in series with the capacitance between P and N:
%        C_PN = C_side / 2 + (the steps joined before)
%    C_side = N_ch C_M sits on each node; P and N in series give C_side / 2
%    (the workbench calls it C_0 = C_TH / 2). The earlier steps sit between
%    P and N directly (A: their own switches ignored). So
%        tau = 2 R C_k C_PN / (C_k + C_PN)  ->  R = tau (C_k + C_PN) / (2 C_k C_PN)
% 3. Width. A switch's width goes as 1 / R. As a yardstick: one unit switch,
%    R_u = tau / (2 C_u), is a switch that lets one unit settle alone.
%    Width of step k = R_u / R_k unit switches.
% 4. Steps below one unit use one unit capacitor with half or a quarter of
%    its charge (charge halving, step 5): their switch sees one unit.
% 5. Not in this step (for later): plate parasitics, the read switches (also
%    in the loop), and the earlier steps' own switches (the workbench and
%    ngspice show a slow tail with the time constant of the largest earlier step).
%
% HAND CHECK (public stand-ins, do this on paper)
% C_side = 16 x 280 fF = 4.48 pF, so C_PN = 2.24 pF before the first step.
% Binary first step 256 LSB = 32 units of 35 fF = 1.12 pF.
% In series: 1.12 x 2.24 / 3.36 = 0.747 pF. Window 400 ps: tau = 52.6 ps.
% R = 52.6 ps / (2 x 0.747 pF) = 35 Ohm.
%
% WHAT THE CODE DOES
%   1) values   2) R and width per step, binary and w_design
%   3) check: the loop equations, stepped in time, settle to e^(-7.6) in the window

clear; close all; clc;
zaan_constants;

%% -----------------------------
% 1) Values
% -----------------------------
Q_LSB  = N_ch * C_M * V_FS / 2^N_bits;
V_REF  = alpha * V_FS / 2;
lsb_u  = 2 * C_u * V_REF / Q_LSB;
tail   = halving_tail(lsb_u);
window = t2_ss + t3_cmp*k_slow + t4_ss - t5_ss;    % step T [s]
tau    = window / n_set;                           % [s]
C_side = N_ch * C_M;                               % on each node [F]
R_u    = tau / (2 * C_u);                          % one unit switch [Ohm]
fprintf('window at ss %.0f ps, %.1f tau: tau = %.1f ps; unit switch R_u = %.0f Ohm\n', ...
        window*1e12, n_set, tau*1e12, R_u);

%% -----------------------------
% 2) R and width per step
% -----------------------------
lists = {[2.^(N_bits-2 : -1 : log2(lsb_u)), tail(1:end-1)], w_design};
names = {'binary', 'w_design'};
for i = 1:2
    w    = lists{i};  n = numel(w);
    C_k  = max(w / lsb_u, 1) * C_u;                % capacitor of every step [F]
    C_PN = C_side/2 + [0, cumsum(C_k)];            % between P and N before every step [F]
    C_PN = C_PN(1:n);
    C_s  = C_k .* C_PN ./ (C_k + C_PN);            % in series [F]
    R    = tau ./ (2 * C_s);                       % largest on-resistance [Ohm]
    W    = R_u ./ R;                               % width [unit switches]
    fprintf('\n%s (%d decisions)\n step [LSB]  units  C_k [fF]  C_PN [pF]  R_on max [Ohm]  width [unit switches]\n', names{i}, n+1);
    for k = 1:n
        fprintf('%10g %6.2f %9.1f %10.2f %15.0f %14.1f\n', w(k), w(k)/lsb_u, C_k(k)*1e15, C_PN(k)*1e12, R(k), W(k));
    end
    fprintf('total width: %.1f unit switches\n', sum(W));
    if i == 1, R1 = R(1); Ck1 = C_k(1); Cp1 = C_PN(1); end
end

%% -----------------------------
% 3) Check: the loop of binary step 1, stepped in time
% -----------------------------
% C_k charged to V_REF, the nodes at 0; i = (v_k - v_PN) / (2 R)
v_k = V_REF;  v_p = 0;  dt = tau / 2000;
for s = 1 : round(window / dt)
    i_l = (v_k - v_p) / (2 * R1);
    v_k = v_k - i_l * dt / Ck1;
    v_p = v_p + i_l * dt / Cp1;
end
left = (v_k - v_p) / V_REF;
fprintf('\nbinary step 1 after the window: %.2e of the step left, e^(-%.1f) = %.2e\n', left, n_set, exp(-n_set));
if abs(left / exp(-n_set) - 1) < 0.01, disp('CHECK OK: R_on gives 7.6 tau in the window'), else, disp('CHECK FAILED'), end

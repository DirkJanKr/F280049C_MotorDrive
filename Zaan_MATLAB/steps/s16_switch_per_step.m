%% ========================================================================
%  STEP 16 of 21   HOW STRONG MUST THE SWITCH OF EVERY STEP BE?
%  (old name: step 9a)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 11 gave the settling window inside one decision. Step 12 said
%    every step settles 7.6 tau in that window. Now we turn that into a
%    circuit number: the largest on-resistance of the switch of every step
%    at the slow corner, and so its width.
%
%  THE QUESTION
%    Every step settles 7.6 time constants inside the window of step 11.
%    How low must the on-resistance of each step's switch be, for plain
%    binary and for the chosen list of step 12b?
%
%  THE STORY (follow the charge)
%    1. One time constant for all. Every step settles in the same window and
%       needs 7.6 tau, so
%           tau = window / 7.6                      the same for every step
%    2. What the switch sees. The step capacitor C_k is joined between the
%       nodes P and N, with one switch on each plate: one loop with 2R in it.
%       The charge flows from C_k through both switches onto the nodes. In
%       that loop C_k is in series with the capacitance between P and N:
%           C_PN = C_side / 2 + (the steps joined before)
%       C_side = N_ch C_M sits on each node; P and N in series give C_side / 2
%       (the workbench calls it C_0 = C_TH / 2). The earlier steps sit between
%       P and N directly (A: their own switches ignored). So
%           tau = 2 R C_k C_PN / (C_k + C_PN)
%           ->  R = tau (C_k + C_PN) / (2 C_k C_PN)
%    3. Width. A switch's width goes as 1 / R. As a yardstick: one unit
%       switch, R_u = tau / (2 C_u), lets one unit capacitor settle alone.
%       Width of step k = R_u / R_k unit switches.
%    4. Steps below one unit use one unit capacitor with half or a quarter of
%       its charge (charge halving, step 08): their switch sees one unit.
%    5. Not in this step (for later): plate parasitics (step 19), the read
%       switches (also in the loop), and the earlier steps' own switches (the
%       workbench and ngspice show a slow tail with the time constant of the
%       largest earlier step).
%
%  HOW WE GOT HERE
%    3 Dec  every step at the full 7.6 tau (you: the simple model).
%    5 Dec  this step: R and width per step for one common window.
%    8 Dec  netlist review: the switch turns on when its gate is a threshold
%           above the node, and the threshold grows with the body effect.
%           With textbook values (A) the overdrive is about 0.24 V instead of
%           0.4 V, so the real switches must be about 1.7 x wider than this
%           step says. The MSB switch gates also load the driver more than the
%           testbench assumed. For later; needs the PDK models.
%
%  HAND CHECK (public stand-ins, do this on paper)
%    C_side = 16 x 280 fF = 4.48 pF, so C_PN = 2.24 pF before the first step.
%    Binary first step 256 LSB = 32 units of 35 fF = 1.12 pF.
%    In series: 1.12 x 2.24 / 3.36 = 0.747 pF. Window 400 ps: tau = 52.6 ps.
%    R = 52.6 ps / (2 x 0.747 pF) = 35 Ohm.
%
%  THE VALUES THIS STEP USES
%    window    step 11 (circuit as it is now, not your approach)   D
%    n_set     7.6 tau                                             U
%    C_u, C_M, N_ch                                                A, A, S
%
%  WHAT YOU SHOULD SEE
%    Two tables (binary, chosen list): per step its capacitor, C_PN, the
%    largest R_on and the width. The first step needs the lowest R. Then
%    "CHECK OK": the loop, stepped in time, leaves exactly e^(-7.6).
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    The switch sizes at 7.6 tau. Step 17 asks how much larger R may be if
%    the redundancy left over is spent on settling.
%  ========================================================================

clear; close all; clc;
zaan_constants;


%% 1) Values
Q_LSB  = N_ch * C_M * V_FS / 2^N_bits;
V_REF  = alpha * V_FS / 2;
lsb_u  = 2 * C_u * V_REF / Q_LSB;                  % LSB per unit capacitor
window = t2_ss + t3_cmp*k_slow + t4_ss - t5_ss;    % step 11 [s]
tau    = window / n_set;                           % [s]
C_side = N_ch * C_M;                               % on each node [F]
R_u    = tau / (2 * C_u);                          % one unit switch [Ohm]
fprintf('window at ss %.0f ps, %.1f tau: tau = %.1f ps; unit switch R_u = %.0f Ohm\n', ...
        window*1e12, n_set, tau*1e12, R_u);


%% 2) The two lists
standard = standard_weights();
binary_list = [standard.binary, standard.tail(1:end-1)];   % binary down to the end, no redundant 1
chosen = chosen_weights();
lists = {binary_list, chosen.weights};
names = {'binary', 'chosen list (step 12b)'};


%% 3) R and width per step
for i = 1 : 2
    w = lists{i};
    n = numel(w);
    units = max(w / lsb_u, 1);                     % units per step (at least one: charge halving)
    C_k   = units * C_u;                           % capacitor of every step [F]
    % Between P and N before step k: half the node capacitance + the steps joined before.
    joined_before = [0, cumsum(C_k)];
    C_PN  = C_side/2 + joined_before(1:n);         % [F]
    C_s   = C_k .* C_PN ./ (C_k + C_PN);           % C_k and C_PN in series [F]
    R     = tau ./ (2 * C_s);                      % largest on-resistance [Ohm]
    W     = R_u ./ R;                              % width [unit switches]
    fprintf('\n%s (%d decisions)\n step [LSB]  units  C_k [fF]  C_PN [pF]  R_on max [Ohm]  width [unit switches]\n', ...
            names{i}, n+1);
    for k = 1 : n
        fprintf('%10g %6.2f %9.1f %10.2f %15.0f %14.1f\n', w(k), w(k)/lsb_u, C_k(k)*1e15, C_PN(k)*1e12, R(k), W(k));
    end
    fprintf('total width: %.1f unit switches\n', sum(W));
    if i == 1                                      % keep binary step 1 for the check
        R_first = R(1);
        C_k_first = C_k(1);
        C_PN_first = C_PN(1);
    end
end


%% 4) Check: the loop of binary step 1, stepped in time
% C_k starts charged to V_REF, the nodes at 0. The current through the loop
% is i = (v_k - v_PN) / (2 R). Every small time step dt the current takes
% charge i dt off C_k and puts it on C_PN.
v_k = V_REF;
v_p = 0;
dt  = tau / 2000;
for s = 1 : round(window / dt)
    i_loop = (v_k - v_p) / (2 * R_first);
    v_k = v_k - i_loop * dt / C_k_first;
    v_p = v_p + i_loop * dt / C_PN_first;
end
left = (v_k - v_p) / V_REF;
fprintf('\nbinary step 1 after the window: %.2e of the step left, e^(-%.1f) = %.2e\n', left, n_set, exp(-n_set));
if abs(left / exp(-n_set) - 1) < 0.01
    disp('CHECK OK: R_on gives 7.6 tau in the window')
else
    disp('CHECK FAILED')
end

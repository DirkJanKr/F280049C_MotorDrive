%% ========================================================================
%  STEP 03 of 21   HOW SMALL MAY A MEMORY CELL BE FOR ITS kT/C NOISE?
%  (old name: step 2a)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Steps 01 and 02 fixed the units and checked the model. Now the first
%    real block: the memory cell. At alpha = 1 everything else follows from
%    its size (the CDAC, the reference charge, the node the comparator sees),
%    so we size it first. The first question about any capacitor: its noise.
%
%  THE QUESTION
%    What is the smallest memory capacitor whose kT/C noise stays within the
%    share of the noise budget we give it?
%
%  THE PHYSICS
%    When a switch opens on a capacitor, a random charge is frozen on it with
%    variance kB T C_M. A read joins N_ch cells on each node, so one node
%    carries N_ch kB T C_M. The two nodes are independent, so for Q+ - Q- the
%    variances add: 2 N_ch kB T C_M.
%    The signal grows with C_M too (Q_LSB = N_ch C_M V_FS / 2^N_bits), and
%    faster: noise grows with sqrt(C_M), signal with C_M.
%
%  THE VALUES THIS STEP USES
%    share = 25 %     A   part of the "other noise" power (step 01) we give
%                         to these cells; a first split of the budget
%    T = 300 K        A   (the timing corner is 85 C; open point)
%
%  WHAT YOU SHOULD SEE (public C_M = 280 fF)
%    noise 0.193 fC rms = 0.044 LSB; smallest C_M for a 25 % share: 26 fF.
%    The simulation agrees with the formula: CHECK OK.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    kT/C does NOT size the memory cell: 26 fF would do. Mismatch does
%    (steps 04 and 05). The 0.193 fC goes into the noise budget (step 07).
%  ========================================================================

clear; close all; clc;
zaan_constants;
rng(1, 'twister');         % fixed random numbers: the same result every run

share = 0.25;              % share of the "other noise" power for these cells   A

% From step 01:
C_TH  = N_ch * C_M;
Q_LSB = C_TH * V_FS / 2^N_bits;


%% 1) The noise charge at the start value of C_M
q_mem = sqrt(2 * N_ch * kB * T * C_M);              % rms [C]
fprintf('C_M = %.0f fF: kT/C noise of a read = %.3f fC rms = %.3f LSB\n', ...
        C_M*1e15, q_mem*1e15, q_mem/Q_LSB);


%% 2) What these cells may take: a share of the other noise
% Step 01: everything else may add as much power as the quantisation,
% Q_LSB^2 / 12. These cells get a quarter of that.
q_allowed = sqrt(share) * Q_LSB / sqrt(12);         % rms [C]
fprintf('allowed (%.0f %% of the other noise power): %.3f fC rms\n', share*100, q_allowed*1e15);


%% 3) The smallest C_M
% Set the noise power equal to the allowed power and solve for C_M:
%     2 N kB T C_M  =  share x (N C_M V_FS / 2^B)^2 / 12
%  -> C_M = 24 kB T 4^B / (share N V_FS^2)
C_M_min = 24 * kB * T * 4^N_bits / (share * N_ch * V_FS^2);
fprintf('smallest C_M for that share: %.1f fF\n', C_M_min*1e15);

% Plot: the noise and the allowed noise, both in LSB, against C_M.
C_list   = logspace(log10(10e-15), log10(1e-12), 50);  % 50 sizes from 10 fF to 1 pF
q_list   = sqrt(2 * N_ch * kB * T * C_list);
LSB_list = N_ch * C_list * V_FS / 2^N_bits;            % one LSB grows with C_M
figure; loglog(C_list*1e15, q_list ./ LSB_list, 'LineWidth', 1.5); hold on; grid on;
loglog(C_list*1e15, sqrt(share)/sqrt(12) * ones(size(C_list)), 'r--');
xlabel('C_M [fF]'); ylabel('noise [LSB rms]');
legend('kT/C of the memory cells', 'allowed share');
title('Memory cell kT/C against its share of the budget');
% (./ divides number by number: every noise value by its own LSB.)


%% 4) Check by simulation: N cells per node, each with its own kT/C charge
% 100000 reads. For every read, each of the 16 cells on node + gets its own
% random charge, and the same for node -. Then we take the spread of Q+ - Q-.
n_reads = 100000;
cells_plus  = sqrt(kB * T * C_M) * randn(N_ch, n_reads);   % 16 rows (cells) x 100000 columns (reads)
cells_minus = sqrt(kB * T * C_M) * randn(N_ch, n_reads);
Q_plus  = sum(cells_plus, 1);     % sum(.., 1) adds the 16 cells of every read
Q_minus = sum(cells_minus, 1);
q_sim = std(Q_plus - Q_minus);
fprintf('\nsimulated %.3f fC rms, formula %.3f fC rms, ratio %.3f\n', q_sim*1e15, q_mem*1e15, q_sim/q_mem);

if abs(q_sim/q_mem - 1) < 0.02
    disp('CHECK OK')
else
    disp('CHECK FAILED')
end

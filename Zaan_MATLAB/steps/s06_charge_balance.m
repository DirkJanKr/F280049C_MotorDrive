%% ========================================================================
%  STEP 06 of 21   THE CHARGE BALANCE AT ALPHA = 1
%  (old name: step 3)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Steps 03 to 05 sized the memory cell. Now the CDAC must be able to
%    cancel the largest input charge the cells can hold. How much CDAC
%    capacitance, at which reference voltage? And because every CDAC step
%    that joins makes the nodes bigger: how much does the comparator's
%    signal shrink during one conversion?
%
%  THE QUESTION
%    Which reference voltage and how much CDAC capacitance balance the
%    full-scale charge, and how much does the node grow?
%
%  HOW WE GOT HERE
%    18 Nov  review: alpha = 1. alpha = N_ch C_M / (2 C_DAC) compares the
%            memory charge with the CDAC (Rabuske eq. 4.58). At alpha = 1:
%            V_REF = 0.5 V, delivered from outside the chip, with the
%            reservoir of Guo 2024. Why not more than 1: a larger alpha gains
%            little (own derivation, THESIS_SOURCES.md) and costs V_REF and
%            reference energy.
%     7 Dec  your local start point: unit capacitor fm4m1 and exactly 4 LSB
%            per unit. One unit moves 2 C_u V_REF, and with alpha = 1 that is
%                LSB per unit = 2 C_u V_REF / Q_LSB = 64 alpha C_u / C_M
%            so 4 LSB per unit needs C_M = 64 x C_u / 4 (zaan_local.m).
%
%  THE FORMULAS (with their source)
%    A capacitor C charged to V_REF and placed across the nodes moves
%    Q = Q+ - Q- by 2 C V_REF (straight: +, crossed: -). The whole CDAC
%    spans 4 V_REF C_DAC, which must equal the full scale:
%        Q_FS = C_TH V_FS = 4 V_REF C_DAC          (Chen 2018, eq. 3, p. 3056)
%    so  V_REF = alpha V_FS / 2  and  C_DAC = Q_FS / (4 V_REF).
%    A capacitor across the two nodes adds 2 C to each node (Rabuske eq. 4.21).
%
%  WHAT YOU SHOULD SEE (public values)
%    V_REF = 0.50 V, C_DAC = 2.24 pF, 8 LSB per unit of 35 fF. One LSB is
%    0.98 mV at the comparator at decision 1 and 0.49 mV at the end:
%    alpha / (1 + alpha) = 50 % is left. CHECK OK.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    V_REF, C_DAC, the LSB per unit capacitor (steps 08 and 12), and the
%    signal at the last node (0.49 mV per LSB) that the comparator must see.
%  ========================================================================

clear; close all; clc;
zaan_constants;

% From step 01:
C_TH  = N_ch * C_M;
Q_FS  = C_TH * V_FS;
Q_LSB = Q_FS / 2^N_bits;


%% 1) What the CDAC must deliver
V_REF = alpha * V_FS / 2;
C_DAC = Q_FS / (4 * V_REF);
fprintf('alpha = %.1f: V_REF = alpha V_FS / 2 = %.2f V\n', alpha, V_REF);
fprintf('C_DAC = Q_FS / (4 V_REF) = %.0f fC / %.1f V = %.2f pF\n', Q_FS*1e15, 4*V_REF, C_DAC*1e12);
fprintf('charge the reference puts on the CDAC per conversion: C_DAC V_REF = %.0f fC\n', C_DAC*V_REF*1e15);

% How many LSB one unit capacitor moves. This number decides where the
% charge halving starts (step 08) and the size of the small steps (step 12).
lsb_per_unit = 2 * C_u * V_REF / Q_LSB;
fprintf('one unit of %.1f fF moves 2 C_u V_REF = %.2f LSB\n\n', C_u*1e15, lsb_per_unit);


%% 2) The node grows: C_TH at decision 1, C_TH + 2 C_DAC at the end
% The comparator sees the voltage V = Q / C_node. One LSB of charge gives
% fewer volts at every decision, because every step that joined made the
% node bigger. Reference case: binary steps. After k - 1 steps, a fraction
% 1 - 2^-(k-1) of the CDAC has joined.
decision = 1 : N_bits;
C_node = zeros(1, N_bits);
V_LSB  = zeros(1, N_bits);
fprintf(' decision   C_node [pF]   1 LSB at the comparator\n');
for k = decision
    C_node(k) = C_TH + 2 * C_DAC * (1 - 2^-(k-1));
    V_LSB(k)  = Q_LSB / C_node(k);
    fprintf('%9d %13.2f %18.3f mV\n', k, C_node(k)*1e12, V_LSB(k)*1e3);
end
fprintf('at the end %.0f %% of decision 1 is left; alpha / (1 + alpha) = %.0f %%\n', ...
        100*C_node(1)/C_node(end), 100*alpha/(1 + alpha));

figure; plot(decision, V_LSB*1e3, 'o-', 'LineWidth', 1.5); grid on;
xlabel('decision'); ylabel('1 LSB at the comparator [mV]');
title('The same charge gives fewer volts as the node grows');


%% 3) Check: binary steps as capacitors add up to the charge balance
step_LSB = [256 128 64 32 16 8 4 2 1];          % the binary steps of step 02
C_steps  = step_LSB * Q_LSB / (2 * V_REF);      % each step moves Q by 2 C V_REF
fprintf('\nbinary capacitors add up to %.3f pF: %d of the %d LSB, the last LSB is the last decision\n', ...
        sum(C_steps)*1e12, sum(step_LSB), 2^(N_bits-1));
alpha_check = C_TH / (2 * C_DAC);
fprintf('alpha back from the capacitances: %.3f\n', alpha_check);

if abs(alpha_check - alpha) < 1e-9
    disp('CHECK OK')
else
    disp('CHECK FAILED')
end

%% ========================================================================
%  STEP 07 of 21   THE NOISE BUDGET SO FAR, AND WHAT IS LEFT FOR THE
%                  COMPARATOR
%  (old name: step 4)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Steps 01 to 06 found several noise sources. Before the CDAC is designed,
%    Cadence already needs a target for the comparator. So we add up what we
%    know, and give the rest to the comparator.
%
%  THE QUESTION
%    Adding up only what the earlier steps have shown, how much of the
%    ENOB 9.5 budget is left for the comparator?
%
%  HOW TO ADD NOISE
%    Every source is first a CHARGE (rms, fC). To compare and add them:
%      divide by one LSB of charge   ->  the same noise in LSB rms
%      square it                     ->  its power in LSB^2
%    Noise sources add in POWER: 3 fC and 4 fC rms together are 5 fC, not 7.
%
%  TWO LISTS, KEPT APART ON PURPOSE
%    STUDIED      worked out and checked in an earlier step
%    PLACEHOLDER  known to exist, not worked out yet. Shown with its
%                 assumption and what is needed to check it, but NOT used
%                 for the comparator target. (Step 20 simulates three of them.)
%    This is the rule of the whole folder: a source only counts once its own
%    step has explained and checked it.
%
%  HOW WE GOT HERE
%    20 Nov  the budget in rms charge first, then in LSB, then as power.
%    24 Nov  memory tones for a differential cell (step 04): 3 dB lower.
%    25 Nov  45 uV target; note: 100 uV would cost only 0.12 bit, and 45 uV
%            needs about 5 times the comparator energy (open decision).
%
%  THE VALUES THIS STEP USES
%    ENOB_aim = 9.5    U   outdated (18 Nov: lower accepted, new target not set)
%    jitter = 1 ps     A   clock jitter on the write, placeholder only
%
%  WHAT YOU SHOULD SEE (public values)
%    Studied sources 1.740 fC rms (ENOB 9.54); 0.404 fC rms is left, so the
%    comparator may have at most 45 uV rms. The placeholders together would
%    bring the ENOB to 9.42 before the comparator.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    The comparator noise target (45 uV rms), used in steps 20 and 21.
%  ========================================================================

clear; close all; clc;
zaan_constants;

% From steps 01 and 06:
C_TH  = N_ch * C_M;
Q_FS  = C_TH * V_FS;
Q_LSB = Q_FS / 2^N_bits;
V_REF = alpha * V_FS / 2;
C_DAC = Q_FS / (4 * V_REF);
C_end = C_TH + 2 * C_DAC;            % the node at the last decision [F]


%% 1) STUDIED sources: their rms charge [C]
sig_cell = A_C_mem / sqrt(C_M*1e15);   % gain spread of one capacitor (step 04)
Q_sig    = Q_FS / (2*sqrt(2));         % rms charge of a full-scale sine [C]

q_quantisation = Q_LSB / sqrt(12);                    % step 01
q_memory_ktc   = sqrt(2 * N_ch * kB * T * C_M);       % step 03, simulated
q_memory_tones = sig_cell / sqrt(2*N_ch) * Q_sig;     % step 04, simulated (differential cell)

studied_name = {'quantisation, ideal 10 bit', 'kT/C of the memory cells', 'memory gain tones, full scale'};
studied_q    = [q_quantisation, q_memory_ktc, q_memory_tones];
studied_from = {'step 01', 'step 03 (simulated)', 'step 04 (simulated)'};
% { } makes a list of texts (a "cell array"); studied_name{2} is the second text.


%% 2) PLACEHOLDERS: rms charge, assumption, and what is needed to check [C]
jitter = 1e-12;                        % clock jitter [s rms]                 A
q_cdac_ktc     = sqrt(4 * kB * T * C_DAC);
q_extra_charge = 0.5 * Q_LSB / sqrt(12);              % the 25 % share of step 05
q_switch_noise = sqrt(2 * kB * T * C_end);
q_jitter       = C_TH * 2*pi*f_max * jitter * V_FS / (2*sqrt(2));

placeholder_name = {'kT/C of the CDAC', 'extra charge per memory cell', ...
                    'switch noise during conversion', 'clock jitter on the write'};
placeholder_q    = [q_cdac_ktc, q_extra_charge, q_switch_noise, q_jitter];
placeholder_why  = {'Rabuske eq. 4.100 (x2 for Q+ - Q-), not simulated yet', ...
                    'the 25 % share allowed in step 05, not a measured value', ...
                    'my estimate, upper bound; Rabuske p. 99 names it, no formula', ...
                    '1 ps rms assumed; formula not worked out together yet'};
placeholder_check = {'own step once the CDAC is designed (step 20)', ...
                     'Cadence Monte Carlo of the cell switch', ...
                     'Cadence noise simulation of comparator with switched CDAC', ...
                     'own step (step 20); jitter spec of the system clock'};


%% 3) Print: charge first, then in LSB, then as power
q_allowed = Q_LSB/sqrt(12) * 2^(N_bits - ENOB_aim);   % everything allowed for the aim, rms [C]
P_allowed = (q_allowed/Q_LSB)^2;                      % the same as power [LSB^2]
P_sig     = (2^N_bits/2)^2 / 2;                       % a full-scale sine [LSB^2]

fprintf('one LSB = %.3f fC; ENOB %.1f allows %.3f fC rms = %.3f LSB = %.4f LSB^2\n\n', ...
        Q_LSB*1e15, ENOB_aim, q_allowed*1e15, q_allowed/Q_LSB, P_allowed);

fprintf('STUDIED                            fC rms   LSB rms     LSB^2   share\n');
P_studied = 0;
for i = 1 : numel(studied_q)
    x = studied_q(i) / Q_LSB;               % this source in LSB rms
    P_studied = P_studied + x^2;            % add in power
    fprintf('%-32s %8.3f %9.3f %9.4f %6.0f %%   %s\n', studied_name{i}, studied_q(i)*1e15, x, x^2, 100*x^2/P_allowed, studied_from{i});
end
ENOB_studied = (10*log10(P_sig/P_studied) - 1.76) / 6.02;
fprintf('%-32s %8.3f %9.3f %9.4f %6.0f %%   ENOB %.2f\n\n', 'sum (in power)', sqrt(P_studied)*Q_LSB*1e15, ...
        sqrt(P_studied), P_studied, 100*P_studied/P_allowed, ENOB_studied);

fprintf('PLACEHOLDERS                       fC rms   LSB rms     LSB^2   share\n');
P_placeholders = 0;
for i = 1 : numel(placeholder_q)
    x = placeholder_q(i) / Q_LSB;
    P_placeholders = P_placeholders + x^2;
    fprintf('%-32s %8.3f %9.3f %9.4f %6.0f %%\n', placeholder_name{i}, placeholder_q(i)*1e15, x, x^2, 100*x^2/P_allowed);
    fprintf('     assumption: %s\n     to check:   %s\n', placeholder_why{i}, placeholder_check{i});
end
ENOB_with_all = (10*log10(P_sig/(P_studied + P_placeholders)) - 1.76) / 6.02;
fprintf('%-32s %8.3f %9.3f %9.4f %6.0f %%   ENOB with them %.2f\n\n', 'sum (in power)', sqrt(P_placeholders)*Q_LSB*1e15, ...
        sqrt(P_placeholders), P_placeholders, 100*P_placeholders/P_allowed, ENOB_with_all);


%% 4) The comparator: its noise v_n becomes a charge v_n C_node at the last decision
% Why the LAST node: an early noisy decision is repaired by the later steps
% (redundancy, step 09). Only the last decision has nothing after it.
left = P_allowed - P_studied;                         % what the studied sources leave [LSB^2]
fprintf('the studied sources leave %.4f LSB^2 = %.3f fC rms\n', left, sqrt(max(left, 0))*Q_LSB*1e15);
if left > 0
    q_comp = sqrt(left) * Q_LSB;
    fprintf('the comparator may add %.3f fC; the node is %.2f pF at the last decision,\n', q_comp*1e15, C_end*1e12);
    fprintf('so v_n = q / C_node = %.0f uV rms at most (before the placeholders)\n', q_comp/C_end*1e6);
else
    fprintf('nothing is left for the comparator\n');
end

figure; bar([studied_q placeholder_q]*1e15); grid on;
xlabel('source: 1-3 studied, 4-7 placeholders'); ylabel('rms charge [fC]');
title('Noise budget so far, as charge');

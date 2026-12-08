%% ========================================================================
%  STEP 01 of 21   THE SPECIFICATION, WRITTEN IN CHARGE
%  (old name: step 0)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    This is the start. Before any circuit exists we write down what the
%    converter must do: full scale, one LSB, and how much noise we may add.
%    Everything later is compared with these numbers.
%
%  THE QUESTION
%    What are the full scale, one LSB and the allowed extra noise, all
%    written as charge?
%
%  WHY CHARGE (decided at the start, used in every step)
%    In a charge-sharing SAR there is no voltage that stays put: the memory
%    cells, the CDAC steps and the comparator all share charge on two nodes.
%    So we count in charge, always as the difference of the two nodes:
%        Q = Q+ - Q-
%    One number per sample, and every error can be added in the same unit.
%
%  THE VALUES THIS STEP USES (all from zaan_constants.m)
%    N_ch = 16 channels     U   the beamformer adds 16 channels per converter
%    C_M = 280 fF           A   start value of the review of 18 Nov
%                               (270.4 fF locally since 7 Dec, see step 06)
%    V_FS = 1 V             U   differential, peak to peak
%    N_bits = 10            U   output bits
%    ENOB_aim = 9.5         U   OUTDATED: an ENOB below 9.5 was accepted on
%                               18 Nov; the new target is not set. It is used
%                               here only to show how a target becomes a budget.
%
%  WHAT YOU SHOULD SEE (public values, C_M = 280 fF)
%    Q_FS = 4480 fC, one LSB = 4.375 fC, quantisation noise 1.263 fC rms.
%    The check prints CHECK OK: an ideal 10-bit converter gives 61.96 dB.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    Q_LSB, the size of one LSB in charge. Every error from now on is
%    compared with it.
%  ========================================================================

clear; close all; clc;
zaan_constants;            % all given values (open zaan_constants.m to see them)


%% 1) The input charge
% A read connects N_ch memory cells to each node at the same time, so each
% node holds C_TH = N_ch C_M. A differential input voltage V then gives the
% charge difference Q+ - Q- = C_TH V.
C_TH = N_ch * C_M;         % memory capacitance on one node during a read [F]
Q_FS = C_TH * V_FS;        % full-scale charge, peak to peak [C]

fprintf('C_TH = N C_M = %d x %.0f fF = %.2f pF per node\n', N_ch, C_M*1e15, C_TH*1e12);
fprintf('full scale Q_FS = C_TH V_FS = %.0f fC\n', Q_FS*1e15);
% How fprintf works (used in every step): it prints the text between the
% quotes. Every % field is filled with the next value after the text:
%   %d    a whole number
%   %.2f  a number with 2 decimals
%   \n    start a new line
% The values are multiplied by 1e15 (fF, fC) or 1e12 (pF) to read easily.


%% 2) One LSB
% Ten bits split the full scale into 2^10 = 1024 equal steps.
Q_LSB = Q_FS / 2^N_bits;   % one LSB of charge [C]
fprintf('one LSB: Q_LSB = Q_FS / 2^%d = %.3f fC\n', N_bits, Q_LSB*1e15);


%% 3) The noise we may add for the ENOB aim
% An ideal converter still rounds every sample to the nearest step. That
% rounding error is spread evenly over one LSB, so its power is Q_LSB^2 / 12
% (rms Q_LSB / sqrt(12)). This is the quantisation noise.
% Every half bit of ENOB less doubles the allowed noise power. So ENOB 9.5
% allows twice the quantisation power: everything else together may add as
% much noise as the quantisation itself.
q_quant   = Q_LSB / sqrt(12);                      % quantisation noise, rms [C]
q_allowed = q_quant * 2^(N_bits - ENOB_aim);       % all noise allowed for the aim, rms [C]
q_other   = sqrt(q_allowed^2 - q_quant^2);         % what is left for everything else [C]

fprintf('quantisation noise: %.3f fC rms (%.3f LSB)\n', q_quant*1e15, q_quant/Q_LSB);
fprintf('allowed in total for ENOB %.1f: %.3f fC rms\n', ENOB_aim, q_allowed*1e15);
fprintf('left for all other noise:       %.3f fC rms (%.3f LSB)\n', q_other*1e15, q_other/Q_LSB);


%% 4) Check: an ideal 10-bit converter gives SNDR = 6.02 B + 1.76 dB
% A full-scale sine has amplitude Q_FS / 2, so its power is (Q_FS/2)^2 / 2.
% Divided by the quantisation power, this must give the textbook formula.
signal_power = (Q_FS/2)^2 / 2;
SNDR = 10*log10(signal_power / q_quant^2);
fprintf('\nideal SNDR = %.2f dB, formula 6.02 x %d + 1.76 = %.2f dB\n', SNDR, N_bits, 6.02*N_bits + 1.76);

if abs(SNDR - (6.02*N_bits + 1.76)) < 0.01
    disp('CHECK OK')
else
    disp('CHECK FAILED')
end

%% ========================================================================
%  STEP 05 of 21   TONES FROM AN EXTRA CHARGE PER MEMORY CELL
%  (old name: step 2c)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 04 looked at a GAIN error per cell (Q = C_M V (1 + e)). A cell can
%    also add a small fixed charge of its own that does not depend on the
%    input, for example the charge injection of its switches: Q = C_M V + q.
%    That is an OFFSET per cell. With V = 0 a gain error gives nothing; an
%    offset still gives q. These tones are there even with the input
%    grounded: Chen 2018 measured them at fs / 8 (p. 3061).
%
%  THE QUESTION
%    How large may the spread of this extra charge over the cells be before
%    its tones matter?
%
%  HAND FORMULA
%    The 16 cells read together have spread sigma_q sqrt(N_ch). Averaged
%    over the 22 cells of a channel it is a constant (DC: a plain offset);
%    the rest, (M - 1) / M of the power, comes out as tones.
%
%  THE VALUES THIS STEP USES
%    share = 25 %   A   part of the "other noise" power for these tones
%    cells of different channels independent                          A
%
%  WHAT YOU SHOULD SEE (public C_M = 280 fF)
%    At most 0.16 fC spread per cell. The simulation follows the formula.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    A specification for the cell switch: at most 0.16 fC spread per cell.
%    Still to check with a Cadence Monte Carlo of the cell switch. Until
%    then it is a placeholder in the noise budget (step 07).
%  ========================================================================

clear; close all; clc;
zaan_constants;
rng(3, 'twister');         % fixed random numbers: the same chips every run

share = 0.25;              % share of the "other noise" power for these tones   A

% From step 01:
Q_LSB = N_ch * C_M * V_FS / 2^N_bits;


%% 1) What these tones may take, and the spread per cell that allows
q_allowed = sqrt(share) * Q_LSB / sqrt(12);                  % all these tones together, rms [C]
sig_max   = q_allowed / sqrt(N_ch * (M_cells-1)/M_cells);    % spread per cell [C]
fprintf('allowed for these tones: %.3f fC rms (%.3f LSB)\n', q_allowed*1e15, q_allowed/Q_LSB);
fprintf('so the spread of the extra charge per cell may be at most %.3f fC\n\n', sig_max*1e15);


%% 2) Check by simulation: grounded input, a few spreads per cell
kdel  = round((0 : N_ch-1) * pitch * sind(theta) / c_sound * fs);   % delays, as in step 04
n_fft = M_cells * 512;
m     = 0 : n_fft-1;
sig_list = [0.05 0.1 0.2 0.5 1] * 1e-15;   % spreads per cell to try [C]
n_chips  = 40;
hand = zeros(size(sig_list));
sim  = zeros(size(sig_list));

fprintf(' spread per cell   tones, hand   tones, sim   largest tone (amplitude)\n');
for i = 1 : numel(sig_list)
    P_tot   = 0;
    biggest = 0;
    for chip = 1 : n_chips
        q = sig_list(i) * randn(N_ch, M_cells);      % the extra charge of every cell [C]
        % No signal: every sample is just the sum of the extra charges of
        % the 16 cells that are read at that moment.
        Q = zeros(1, n_fft);
        for j = 1 : N_ch
            Q = Q + q(j, mod(m - kdel(j), M_cells) + 1);
        end
        Q = Q - mean(Q);                     % the DC part is a plain offset, not a tone
        P_tot   = P_tot + mean(Q.^2) / n_chips;           % average power of the tones
        biggest = max(biggest, max(abs(fft(Q))) * 2/n_fft); % FFT value -> tone amplitude
    end
    hand(i) = sig_list(i) * sqrt(N_ch * (M_cells-1)/M_cells);
    sim(i)  = sqrt(P_tot);
    fprintf('%12.2f fC %10.3f fC %10.3f fC %12.3f fC\n', sig_list(i)*1e15, hand(i)*1e15, sim(i)*1e15, biggest*1e15);
end
fprintf('\none LSB is %.2f fC\n', Q_LSB*1e15);

figure; loglog(sig_list*1e15, hand*1e15, 'b-', 'LineWidth', 1.5); hold on; grid on;
loglog(sig_list*1e15, sim*1e15, 'ko');
loglog(sig_list*1e15, q_allowed*1e15*ones(size(sig_list)), 'r--');
xlabel('spread of the extra charge per cell [fC]'); ylabel('all tones together [fC rms]');
legend('hand formula', 'simulation', 'allowed');
title('Extra charge per cell: tones against the allowed share');

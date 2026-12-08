%% ========================================================================
%  STEP 21 of 21   CALIBRATION, THE SECOND ROUNDING, AND THE FIRST HONEST ENOB
%  (old name: step 8)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Every earlier step looked at one error at a time. This last step
%    switches them ALL on together, calibrates every chip, and measures
%    what comes out: ENOB, DNL and INL.
%
%  THE QUESTION
%    With every error of steps 03 to 20 on, what ENOB, DNL and INL does the
%    output reach after calibration? Does the rounding of the calibrated sum
%    cost ENOB, and does one more half-LSB step help (12 or 13 decisions,
%    an open decision)?
%
%  THE STORY
%    1. Calibration. The chip's steps are not their nominal size (mismatch,
%       parasitic gain). A known input (here: random inputs, foreground) is
%       converted; least squares finds the weight of every decision that best
%       rebuilds the input from the decisions. Those 12 or 13 numbers are the
%       LUT (decided 18 Nov: external calibration with a LUT). From then on
%       the output is the sum of the decisions times the LUT.
%    2. The second rounding. The sum has its own resolution: the last step
%       leaves an error of up to half the last step. That sum is then rounded
%       to an output code. With nominal weights the sum always lands on the
%       half-LSB grid and rounding adds nothing. With calibrated weights it
%       lands anywhere, so rounding adds a second error. Two independent
%       errors of 1 LSB width add in power: 1/12 + 1/12 = 1/6 LSB^2, so
%       0.5 bit lost. A finer last step (half an LSB, one more decision)
%       shrinks the first error to 1/48 LSB^2: 1/12 + 1/48 = 5/48, only
%       0.16 bit lost.
%    3. The ENOB. Rabuske eq. 4.73: the error power is the ideal 1/12 LSB^2
%       plus the mean square of the INL. Random noise adds on top:
%           P = 1/12 + mean(INL^2) + q_noise^2          [LSB^2]
%           ENOB = 10 - 0.5 log2(P / (1/12))
%       The simulated FFT must agree with this.
%
%  HOW WE GOT HERE
%    18 Nov  external calibration with a LUT (you, review).
%    23 Nov  this step (old 8), first with a 10-bit output.
%     7 Dec  you: round the calibrated sum to N_out = 12 bit (1/4 LSB) for
%            now, so the second rounding is small. 10 bit is parked.
%            DNL and missing codes are not shown at 12 bit (a 12-bit word
%            skips codes on purpose).
%     7 Dec  now run on the standard list of step 12.
%     8 Dec  now run on the chosen list of step 12b; the offset is the output
%            offset s_os = 2 LSB (A).
%
%  A CONTRADICTION TO FLAG
%    The project rule says the output is 10 bits. This step rounds to 12 bit
%    (your 7 Dec choice, for now). At 10 bit the second rounding costs about
%    0.3 to 0.5 bit (12 decisions). Which one the chip delivers is open.
%
%  HAND CHECK (public stand-ins, 10-bit output)
%    Random noise in LSB^2 (steps 03 and 20): memory kT/C 0.0019 + CDAC kT/C
%    0.0019 + comparator 0.0086 = 0.0124.
%    12 decisions: P = 1/12 + 1/12 + 0.0124 = 0.179  -> ENOB = 10 - 0.5 log2(0.179 x 12) = 9.45
%    13 decisions: P = 1/12 + 1/48 + 0.0124 = 0.117  -> ENOB = 10 - 0.5 log2(0.117 x 12) = 9.76
%    Memory tones: full-scale sine 512^2 / 2 = 131072 LSB^2, x 10^(-6.26) = 0.072 LSB^2.
%    Eq. 4.73 with the INL of a noise-free ramp comes out a bit LOWER than
%    the FFT: noise dithers the rounding, so the static INL overstates its cost.
%
%  THE VALUES THIS STEP USES
%    weights chosen_weights.m (D); output offset s_os 2 LSB (A); v_n 45 uV (A);
%    n_set 7.6 tau (U); memory kT/C (step 03, D); memory tones (step 04, D);
%    N_out 12 (U, for now); 10 chips, seed 8.
%
%  WHAT YOU SHOULD SEE
%    - the ideal check gives ENOB 10.0: the bench is right;
%    - without calibration the mismatch costs ENOB;
%    - calibrated with 12 and with 13 decisions: the ENOB, and with the
%      memory tones added in power;
%    - "CHECK OK": ideal 10 bit, and eq. 4.73 is a lower bound of the FFT.
%
%  WHAT THIS STEP GIVES
%    The first ENOB with everything on. A MATLAB estimate, not yet trusted:
%    switch noise, plate parasitics and the real comparator are still missing.
%  ========================================================================

clear; close all; clc;
zaan_constants;
C_TH   = N_ch * C_M;
Q_LSB  = C_TH * V_FS / 2^N_bits;
V_REF  = alpha * V_FS / 2;
lsb_u  = 2 * C_u * V_REF / Q_LSB;                  % LSB per unit capacitor
sigma_unit = A_C / sqrt(C_u * 1e15);               % relative spread of one unit
chosen = chosen_weights();


%% 1) The errors
% s_os and n_set come from zaan_constants (every step settles n_set tau)
v_n      = 45e-6;                                  % comparator noise [V rms] (step 07)   A (target)
q_mem    = sqrt(2 * N_ch * kB * T * C_M);          % memory kT/C on the input [C rms] (step 03)
% memory gain tones, differential cell (step 04)   D
tone_dBc = 10*log10((A_C_mem/sqrt(C_M*1e15))^2 / (2*N_ch));
n_chips  = 10;
N_out    = 12;                                     % output word [bits]: 12 for now (7 Dec)   U
q_out    = Q_LSB * 2^(N_bits - N_out);             % one output code [C]


%% 2) The test signals
N_fft   = 4096;
periods = 1301;                                    % coherent sine: 1301 periods in 4096 samples
f_in    = periods / N_fft * fs;                    % 12.7 MHz, near f_max
A_sin   = 0.95 * 512 * Q_LSB;                      % -0.45 dBFS [C]
x_sine  = A_sin * sin(2*pi*periods*(0:N_fft-1)/N_fft);
x_ramp  = (-511.5 : 0.02 : 511.5) * Q_LSB;         % slow ramp for DNL and INL [C]
x_calib = (rand(1, 4e4) - 0.5) * 1020 * Q_LSB;     % calibration inputs [C]
% (x_calib is drawn before rng(8) below: kept as it was, so the numbers stay the same)


%% 3) Four cases, 10 chips each
cases = {'ideal, nominal weights', 'all errors, no calibration', ...
         'all errors, calibrated, 12 decisions', 'all errors, calibrated, 13 decisions'};
results = zeros(numel(cases), 5);    % ENOB fft, ENOB eq. 4.73, DNL max, INL max, missing codes
rng(8, 'twister');

for c = 1 : numel(cases)

    % The weights: case 4 has one more half-LSB step at the end.
    w = chosen.weights;
    if c == 4
        w = [chosen.weights 0.5];
    end
    n = numel(w);

    % Mismatch per step (as step 08): a step of m units has spread sigma_unit / sqrt(m).
    units = w / lsb_u;
    sigma_step = sigma_unit ./ sqrt(max(units, 1));
    sigma_step(units < 1) = sigma_unit;            % below one unit: one unit, its own spread

    chip.C_node      = C_TH + [0, cumsum(2 * max(units, 1) * C_u)];
    chip.q_pre       = 2 * sqrt(kB * T * w * Q_LSB / (2*V_REF));   % CDAC kT/C per step [C]
    chip.q_mem       = q_mem;
    chip.v_n         = v_n;
    chip.output_offset = s_os;                     % [LSB]
    chip.Q_LSB       = Q_LSB;
    chip.settle_left = exp(-n_set);
    chip.errors_on   = (c > 1);                    % case 1 is the ideal check

    per_chip = zeros(n_chips, 5);
    for k_chip = 1 : n_chips

        % This chip's real steps
        chip.Q_real = w * Q_LSB .* (1 + chip.errors_on * sigma_step .* randn(1, n));

        % --- Calibration: least squares from the decisions to the input -> LUT
        if c >= 3
            decisions = convert_with_errors(x_calib, chip, 1);
            LUT = [decisions', ones(numel(x_calib), 1)] \ x_calib';
            % (A \ b solves A * LUT = b in the least-squares sense)
        else
            LUT = [w, w(end)/2, 0]' * Q_LSB;       % nominal weights, no calibration
        end

        % --- Sine -> FFT -> ENOB
        decisions = convert_with_errors(x_sine, chip, 1);
        y = read_with_lut(decisions, LUT, q_out, N_out, Q_LSB);
        Y = abs(fft(y)).^2;
        Y = Y(2 : N_fft/2);                        % leave out DC
        P_signal = Y(periods);
        P_noise  = sum(Y) - P_signal;
        SNDR = 10*log10(P_signal/P_noise) + 20*log10(512*Q_LSB/A_sin);   % referred to full scale
        per_chip(k_chip, 1) = (SNDR - 1.76) / 6.02;

        % --- Slow ramp without noise -> DNL, INL
        decisions = convert_with_errors(x_ramp, chip, 0);
        y    = read_with_lut(decisions, LUT, q_out, N_out, Q_LSB);
        code = round(y * Q_LSB / q_out - 0.5);     % back to the integer code
        count = accumarray(code(:) + 2^(N_out-1) + 1, 1, [2^N_out 1])';   % hits per code
        width = count(2:end-1) * 0.02 * Q_LSB / q_out;   % code widths
        dnl   = width / mean(width) - 1;
        inl   = cumsum(dnl);
        inl   = (inl - mean(inl)) * q_out / Q_LSB;  % [LSB], best-fit offset removed

        % --- Rabuske eq. 4.73 plus random noise
        q_random2 = chip.errors_on * ((q_mem/Q_LSB)^2 + sum((chip.q_pre/Q_LSB).^2) + ...
                    (v_n*chip.C_node(end)/Q_LSB)^2);
        % (the second rounding needs no extra term: it shows up as uneven
        %  code widths, so it is already inside the INL)
        P = (q_out/Q_LSB)^2/12 + mean(inl.^2) + q_random2;
        per_chip(k_chip, 2) = N_bits - 0.5*log2(P*12);
        per_chip(k_chip, 3) = max(abs(dnl));
        per_chip(k_chip, 4) = max(abs(inl));
        per_chip(k_chip, 5) = sum(dnl <= -1 + 1e-9);
        if N_out > N_bits                          % finer than the converter: codes are skipped on purpose
            per_chip(k_chip, 3) = NaN;
            per_chip(k_chip, 5) = NaN;
        end
    end
    results(c, :) = mean(per_chip, 1);
    results(c, 5) = max(per_chip(:, 5));           % missing codes: the worst chip
end


%% 4) Results
fprintf('%-38s  ENOB fft  ENOB eq.4.73  DNL max  INL max  missing codes (worst chip)\n', 'case (mean of 10 chips)');
for c = 1 : numel(cases)
    fprintf('%-38s  %7.2f  %10.2f  %7.2f  %7.2f  %6d\n', cases{c}, results(c, :));
end
for c = 3 : 4
    SNDR  = 6.02*results(c,1) + 1.76;
    total = -10*log10(10^(-SNDR/10) + 10^(tone_dBc/10));   % add the tones in power
    fprintf('%s, with the memory tones (%.1f dBc): ENOB %.2f\n', cases{c}, tone_dBc, (total - 1.76)/6.02);
end
fprintf('gap ENOB fft - eq. 4.73: %.2f (12 decisions), %.2f (13 decisions)\n', ...
        results(3,1)-results(3,2), results(4,1)-results(4,2));
if abs(results(1,1) - 10) < 0.05 && all(results(3:4,1) - results(3:4,2) > -0.05)
    disp('CHECK OK: ideal gives 10 bit; Rabuske eq. 4.73 (static INL) is a lower bound')
else
    disp('CHECK FAILED')
end

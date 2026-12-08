%% ========================================================================
%  STEP 08 of 21   A BINARY CDAC BUILT FROM REAL CAPACITORS: HOW BAD IS
%                  ITS DNL, AND WHICH DNL FORMULA IS RIGHT?
%  (old name: step 5)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 06 gave the total CDAC capacitance. Now we build it from real unit
%    capacitors, each a little off (A_C), as plain binary steps, and see
%    what happens. Plain binary on purpose: this step shows the PROBLEM.
%    Redundancy, the cure, starts in step 09.
%
%  THE QUESTION
%    What DNL does a plain binary charge-sharing CDAC have? And which of the
%    two formulas we had is right? They differ by a factor 2:
%      A (backup slide 51):     sigma_DNL = 2^B     A_C / sqrt(C_DAC in fF)
%      B (our own reasoning):   sigma_DNL = 2^(B-1) A_C / sqrt(C_DAC in fF)
%
%  HOW WE GOT HERE
%    18 Nov  review: "binary needs 94 pF for 3 sigma DNL < 0.5 LSB" (formula A).
%    20 Nov  this step, capacitor by capacitor: formula B describes the DNL
%            (the width of a code); formula A describes something else (the
%            jump of the output with real weights). So 94 pF was 4 times too
%            much: B needs about 23.5 pF (with A_C = 0.0499, MIM).
%    25 Nov  PDK Monte Carlo: MOM looked 30 times better than MIM.
%     2 Dec  the foundry: that MOM model is "very ideal"; use a baseline or a
%            worst-case coefficient. You decided: keep redundancy and
%            calibration in the CDAC.
%     7 Dec  worst case, from the area of your MOM unit cell (zaan_local.m, NDA).
%            With it, plain binary has so much spread that the linear
%            formulas no longer hold (DNL cannot go below -1): the check then
%            says "not valid here" and binary is simply not usable.
%            That is the reason for steps 09 to 12.
%
%  HOW A CHIP IS BUILT HERE
%    Whole steps (256 ... down to one unit): n units in parallel, every unit
%    with its own error. Charged to V_REF and placed across the nodes, a step
%    moves 2 V_REF times the sum of its real units.
%    Steps below one unit (charge halving): one source unit, charged to
%    V_REF, shares its charge with a fresh empty unit. The charge splits by
%    the ratio of the two REAL capacitors: q_h = q_src C_h / (C_src + C_h).
%    So the halving steps carry mismatch too, and because the same source is
%    reused, their errors are linked. (Charge halving after Craninckx 2007;
%    the exact sequence is A.) The memory cells are ideal in this step.
%
%  HOW THE DNL IS MEASURED (the standard way)
%    A slow ramp over the whole range. Count how many ramp points land in
%    each output code: that is the width of the code on the input axis.
%    DNL(code) = width / average width - 1. A width of 0 (DNL = -1) is a
%    missing code. INL(code) = the sum of the DNL up to that code.
%
%  WHAT YOU SHOULD SEE
%    Public values (A_C 0.0103, 35 fF units, C_DAC 2.24 pF): DNL of code 0
%    follows formula B, the output jump follows formula A: CHECK OK.
%    Your local values (worst case): "CHECK NOT VALID HERE ... binary is not
%    usable". Both are the right answer for their values.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    The spread of every step (used by errors_per_decision.m), and the
%    reason we need redundancy.
%  ========================================================================

clear; close all; clc;
zaan_constants;
rng(4, 'twister');         % fixed random numbers: the same chips every run

% From steps 01 and 06:
C_TH  = N_ch * C_M;
Q_FS  = C_TH * V_FS;
Q_LSB = Q_FS / 2^N_bits;
V_REF = alpha * V_FS / 2;
C_DAC = Q_FS / (4 * V_REF);


%% 1) The unit capacitor and the binary steps
sigma_unit   = A_C / sqrt(C_u * 1e15);          % relative spread of one unit
lsb_per_unit = 2 * C_u * V_REF / Q_LSB;         % one unit moves 2 C_u V_REF (step 06)
w = 2.^(N_bits-2 : -1 : 0);                     % binary steps: 256 128 ... 1 [LSB]
% (a : -1 : b counts down from a to b; 2.^x is 2 to the power of every element)

% Which steps are whole units, and how many units each; the rest are halving steps.
is_whole = w >= lsb_per_unit;                   % true for the steps of one unit or more
n_whole  = round(w(is_whole) / lsb_per_unit);   % units per whole step, e.g. 32 16 8 4 2 1
n_half   = sum(w < lsb_per_unit);               % how many halving steps, e.g. 3 (4, 2, 1 LSB)
fprintf('unit %.0f fF = %.0f LSB, spread %.2f %%; whole steps use %d units, halving uses %d more\n', ...
        C_u*1e15, lsb_per_unit, sigma_unit*100, sum(n_whole), n_half + 1);


%% 2) Build the chips: every unit capacitor gets its own error
n_chips = 500;
Q_real  = zeros(n_chips, numel(w));             % the real charge every step moves [C]
for chip = 1 : n_chips
    k = 0;                                      % which step we are filling
    % Whole steps: add up their real units.
    for i = 1 : numel(n_whole)
        real_units = C_u * (1 + sigma_unit * randn(1, n_whole(i)));
        C_step = sum(real_units);
        k = k + 1;
        Q_real(chip, k) = 2 * V_REF * C_step;
    end
    % Halving steps: one source unit shares its charge again and again.
    C_src = C_u * (1 + sigma_unit * randn);     % the source unit, with its own error
    q_src = C_src * V_REF;                      % its charge
    for i = 1 : n_half
        C_h   = C_u * (1 + sigma_unit * randn); % a fresh empty unit, with its own error
        q_h   = q_src * C_h / (C_src + C_h);    % the charge splits by the real ratio
        q_src = q_src - q_h;
        k = k + 1;
        Q_real(chip, k) = 2 * q_h;              % placed across the nodes
    end
end
Q_nom = w * Q_LSB;                              % the nominal (design) step charges [C]

% The spread of every step: measured over the 500 chips, and expected.
sig_Q = std(Q_real) / Q_LSB;                    % std works column by column: one value per step [LSB]
fprintf('\nstep [LSB]  units   spread measured [LSB]   expected sqrt(n) x %.3f LSB\n', lsb_per_unit*sigma_unit);
for k = 1 : numel(w)
    if k <= numel(n_whole)
        expected = sqrt(n_whole(k)) * lsb_per_unit * sigma_unit;
        fprintf('%9d  %5d   %10.4f            %10.4f\n', w(k), n_whole(k), sig_Q(k), expected);
    else
        fprintf('%9d  halved  %9.4f            (from the halving ratio)\n', w(k), sig_Q(k));
    end
end


%% 3) Every chip converts a slow ramp over the FULL range
% The real charges go onto the nodes; the output adds the NOMINAL weights
% (no calibration). The same decisions are also added with the REAL weights
% (Q_rw), to see the output jump that formula A describes.
dx    = 0.01;                                   % ramp step [LSB]
x     = -513 : dx : 513;                        % input charge [LSB]
codes = -512 : 511;                             % all output codes
inner = 2 : numel(codes) - 1;                   % codes -511 ... 510 (the two end codes are open)
DNL   = zeros(n_chips, numel(inner));           % DNL of every inner code [LSB]
INL   = zeros(n_chips, numel(inner));           % INL at the top edge of every code [LSB]
gap   = zeros(1, n_chips);                      % jump of the real-weight output at mid-scale
i_up  = find(x > 0, 1);                         % first ramp point above zero
i_dn  = find(x < 0, 1, 'last');                 % last ramp point below zero

for chip = 1 : n_chips
    left  = x * Q_LSB;                          % charge still on the nodes
    Q_out = zeros(size(x));                     % output with nominal weights
    Q_rw  = zeros(size(x));                     % output with real weights
    for k = 1 : numel(w)
        sign_k = ones(size(left));
        sign_k(left < 0) = -1;
        left  = left  - sign_k * Q_real(chip, k);   % the real charge goes onto the nodes
        Q_out = Q_out + sign_k * Q_nom(k);          % the converter adds the nominal weight
        Q_rw  = Q_rw  + sign_k * Q_real(chip, k);   % the same decisions, real weights
    end
    sign_k = ones(size(left));
    sign_k(left < 0) = -1;
    Q_out = Q_out + sign_k * Q_nom(end) / 2;
    code  = round(Q_out/Q_LSB - 0.5);           % output code -512 ... 511

    % Count how many ramp points gave each code: a histogram.
    % (accumarray adds a 1 into box "code + 513" for every ramp point.)
    count = accumarray(code(:) + 513, 1, [numel(codes) 1])';
    width = count(inner) * dx;                  % width of every code on the input axis [LSB]
    average_width = mean(width);                % end-point line: the average width
    DNL(chip, :) = width / average_width - 1;
    INL(chip, :) = cumsum(DNL(chip, :));        % cumsum: running sum, the INL up to every code

    % The jump between the two real-weight outputs on either side of mid-scale,
    % minus the jump the nominal weights would give.
    gap(chip) = (Q_rw(i_up) - Q_rw(i_dn)) / Q_LSB - (Q_nom(1) - sum(Q_nom(2:end))) * 2 / Q_LSB;
end
i0 = find(codes(inner) == 0);                   % position of code 0 (just above mid-scale)


%% 4) The two formulas
form_A = 2^N_bits     * A_C / sqrt(C_DAC*1e15);
form_B = 2^(N_bits-1) * A_C / sqrt(C_DAC*1e15);
form_B_exact = sqrt(sum(sig_Q.^2));             % every step error counted once, in power


%% 5) Results
sDNL = std(DNL);                                % spread of every code over the chips
sINL = std(INL);
[largest_sDNL, cD] = max(sDNL);                 % the largest spread, and at which code
[largest_sINL, cI] = max(sINL);
worst_DNL_per_chip = max(abs(DNL), [], 2);      % max(.., [], 2): the largest per row, so per chip
worst_INL_per_chip = max(abs(INL), [], 2);
chips_missing = 0;
for chip = 1 : n_chips
    if any(DNL(chip, :) <= -1 + 1e-9)           % a code of width 0
        chips_missing = chips_missing + 1;
    end
end

fprintf('\nover %d chips, measured:\n', n_chips);
fprintf('  DNL of code 0 (input width):       spread %.3f LSB\n', sDNL(i0));
fprintf('  largest DNL spread of any code:    %.3f LSB at code %d\n', largest_sDNL, codes(inner(cD)));
fprintf('  largest INL spread of any code:    %.3f LSB at code %d\n', largest_sINL, codes(inner(cI)));
fprintf('  worst |DNL| per chip: median %.2f LSB;  worst |INL| per chip: median %.2f LSB\n', ...
        median(worst_DNL_per_chip), median(worst_INL_per_chip));
fprintf('  jump of the real output at mid:    spread %.3f LSB\n', std(gap));
fprintf('formulas:\n');
fprintf('  A  2^B A_C / sqrt(C_DAC)       = %.3f LSB\n', form_A);
fprintf('  B  2^(B-1) A_C / sqrt(C_DAC)   = %.3f LSB  (exact sum of step errors: %.3f)\n', form_B, form_B_exact);
fprintf('chips with at least one missing code (DNL = -1): %.1f %%\n', 100*chips_missing/n_chips);
fprintf('\nfor 3 sigma DNL < 0.5 LSB (input width): C_DAC = %.1f pF with formula B, %.1f pF with A\n', ...
        (6 * 2^(N_bits-1) * A_C)^2 / 1000, (6 * 2^N_bits * A_C)^2 / 1000);

% What each formula describes:
% B: the width of a code on the input axis. Its lower edge is the first
%    decision, which compares with zero and needs no capacitor, so every step
%    error counts once.
% A: the jump between the two output values on either side of mid-scale when
%    the decisions are read with the real weights. Both outputs carry the same
%    error with opposite sign, so the difference is that error twice.
% INL: at mid-scale the end-point line passes through zero (the converter is
%    symmetric), so the INL next to mid-scale is the DNL of code 0 itself.
if form_B_exact > 0.5
    % The formulas add small errors linearly. Near 1 LSB codes go missing; a
    % code width cannot go below 0 (DNL -1), so the measured spread falls
    % below the formula. To check the bench itself, run with A_C / 3.
    fprintf('CHECK NOT VALID HERE: the spread (%.2f LSB) is too large for the linear formulas; binary is not usable\n', form_B_exact)
elseif abs(sDNL(i0)/form_B_exact - 1) < 0.1 && abs(std(gap)/form_A - 1) < 0.1
    disp('CHECK OK: DNL follows formula B, the output jump follows formula A')
else
    disp('CHECK FAILED')
end


%% 6) The ladder: staircase, DNL and INL of the worst chip, and the 3 sigma band
[worst_value, wc] = max(worst_DNL_per_chip);   % the chip with the worst DNL
left  = x * Q_LSB;                             % convert it again for the staircase
Q_out = zeros(size(x));
for k = 1 : numel(w)
    sign_k = ones(size(left));
    sign_k(left < 0) = -1;
    left  = left - sign_k * Q_real(wc, k);
    Q_out = Q_out + sign_k * Q_nom(k);
end
sign_k = ones(size(left));
sign_k(left < 0) = -1;
code_wc = round((Q_out + sign_k * Q_nom(end)/2) / Q_LSB - 0.5);
zoom = abs(x) <= 6;                            % only the part around mid-scale
figure;
subplot(3,1,1);
plot(x(zoom), code_wc(zoom), 'b', x(zoom), floor(x(zoom)), 'k--'); grid on;
xlabel('input charge [LSB]'); ylabel('code');
legend('worst chip', 'ideal', 'Location', 'northwest');
title(sprintf('Ladder around mid-scale: binary CDAC from %.1f fF units, no calibration', C_u*1e15));
subplot(3,1,2);
plot(codes(inner), DNL(wc,:), 'b', codes(inner), 3*sDNL, 'r', codes(inner), -3*sDNL, 'r'); grid on;
xlabel('code'); ylabel('DNL [LSB]'); legend('worst chip', '\pm 3\sigma over chips');
subplot(3,1,3);
plot(codes(inner), INL(wc,:), 'b', codes(inner), 3*sINL, 'r', codes(inner), -3*sINL, 'r'); grid on;
xlabel('code'); ylabel('INL [LSB]'); legend('worst chip', '\pm 3\sigma over chips');

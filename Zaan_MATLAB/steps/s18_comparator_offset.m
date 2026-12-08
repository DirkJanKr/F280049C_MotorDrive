%% ========================================================================
%  STEP 18 of 21   HOW MUCH OFFSET MAY THE COMPARATOR HAVE?
%  (old name: step 7f)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 17 spent the leftover tolerance on settling. The same leftover can
%    instead absorb comparator offset. This step asks how much offset the
%    weights can take, first for plain binary (Rabuske 4.6), then for the
%    standard list (step 12) and the chosen list (step 12b).
%
%  THE QUESTION
%    How large may the comparator offset be (after its own calibration)
%    with binary weights, with the standard list and with the chosen list?
%
%  THE STORY (follow the charge)
%    The comparator decides on the voltage V = Q / C_node, plus its offset
%    v_os. In charge it compares Q with q_os = v_os C_node. The node grows
%    with every step that is connected (step 06): from C_TH at decision 1 to
%    C_end = C_TH + 2 C_DAC at the last one. So the same voltage offset is a
%    GROWING charge.
%    The part every decision shares (v_os C_end) only shifts the whole
%    output: an ADC offset, (1 + 1/alpha) v_os referred to the input
%    (Rabuske eq. 4.63), removed by calibration. What is left differs per
%    decision, so it is a fixed error, exactly the offset term of step 10:
%        e_k = v_os (C_end - C_node,k) / Q_LSB          [LSB]
%    It is largest at decision 1: v_os 2 C_DAC / Q_LSB = v_os / (alpha V_LSB),
%    which is Rabuske's worst DNL (eq. 4.59). Binary has no tolerance, so
%    above 1 LSB codes go missing (eq. 4.60). Redundancy gives every decision
%    a tolerance, and the offset must fit in it together with mismatch and
%    settling.
%    Written as the output offset s = v_os C_end / Q_LSB (8 Dec, step 12b):
%    the part left at decision k is s (C_end - C_node,k) / C_end, and the
%    steps must reach 512 + mismatch + |s|, because the whole range shifts.
%
%  HOW WE GOT HERE
%    20 Nov  this step (old 7f), checked against Rabuske.
%    23 Nov  you: background offset calibration as Chen 2018 (an extra
%            comparison and a charge pump). After it 1 mV is left (A, step 10).
%     7 Dec  now run on the standard list of step 12.
%     8 Dec  the range is now part of the limit (list_carries.m); the offset
%            is written as output offset s in LSB; both lists compared.
%
%  HAND CHECK (do this on paper, public stand-ins)
%    v_os = 1 mV:  2 C_DAC = 4.48 pF,  Q_LSB = 4.375 fC
%    e_1 = 1e-3 V x 4.48e-12 F / 4.375e-15 C = 1.02 LSB
%    Rabuske: 1 mV / (1 x 0.977 mV) = 1.02 LSB. The same number.
%    15 mV would be 15.4 LSB at decision 1.
%
%  THE VALUES THIS STEP USES
%    weights standard_weights.m and chosen_weights.m (D); n_set 7.6 tau (U);
%    s_os_raw 6 LSB (S, Chen 2018 p. 123, his design); 100 chips, seed 7.
%
%  WHAT YOU SHOULD SEE
%    1) binary: measured worst DNL equals Rabuske's formula; codes go
%       missing above about 1 mV.
%    2) both lists: the largest output offset and what limits it (the
%       range or a decision); a table for the chosen list at its limit.
%       Public: about 2.7 LSB for the standard list, 13 LSB for the chosen.
%    3) chips at the limit convert right (CHECK OK); at twice the limit
%       they go wrong.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    How far the offset calibration must bring the output offset down: below
%    the limit of the chosen list. Compare with Chen: 6 LSB before his
%    calibration, -1 LSB after.
%  ========================================================================

clear; close all; clc;
zaan_constants;
C_TH        = N_ch * C_M;
Q_LSB       = C_TH * V_FS / 2^N_bits;
V_REF       = alpha * V_FS / 2;
V_LSB       = V_FS / 2^N_bits;
settle_left = exp(-n_set);                     % every step settles n_set tau (simple model)


%% 1) Binary, ideal capacitors: does Rabuske's DNL formula hold?
binary_lsb    = 2.^(N_bits-2 : -1 : 0);                    % 256 ... 1 [LSB]
binary_charge = binary_lsb * Q_LSB;                        % [C]
% The node at every decision: C_TH plus both plates of every step joined so far.
added_capacitance = cumsum(2 * binary_charge / (2*V_REF));
C_node = C_TH + [0, added_capacitance];                    % [F]
x = (-512.5 : 0.01 : 511.5) * Q_LSB;                       % a slow ramp [C]

fprintf('binary:  v_os [mV]  worst DNL measured  Rabuske v_os/(alpha V_LSB)  missing codes\n');
for v_offset = [0.25 0.5 0.9 1.5 3] * 1e-3
    setup = ideal_setup(binary_charge);
    setup.offset_charge = v_offset * C_node;               % the same voltage, a growing charge
    y    = one_conversion(x, setup);
    code = round(y / Q_LSB - 0.5);                         % output code, -512 ... 511
    % Count how often every code appears (accumarray counts per code number).
    count = accumarray(code(:) + 513, 1, [1024 1])';
    dnl   = count(2:end-1) * 0.01 - 1;                     % ramp step 0.01: 100 hits = 1 LSB wide
    fprintf('         %6.2f      %8.2f LSB          %8.2f LSB              %d\n', ...
            v_offset*1e3, max(abs(dnl)), v_offset/(alpha*V_LSB), sum(dnl <= -1 + 1e-9));
end


%% 2) The two lists: the largest output offset, range included (list_carries.m)
values   = design_values();
standard = standard_weights();
chosen   = chosen_weights();
lists    = {standard.weights, chosen.weights};
names    = {'standard list (step 12)', 'chosen list (step 12b)'};
s_limit  = zeros(1, 2);
fprintf('\n');
for i = 1 : 2
    [s_limit(i), why] = largest_output_offset(lists{i}, settle_left, values);
    ideal = errors_per_decision(lists{i}, 0, 0, values);
    fprintf('%-24s %s\n   largest output offset %.2f LSB = %.2f mV at the comparator (limited by %s)\n', ...
            names{i}, num2str(lists{i}), s_limit(i), 1e3*s_limit(i)*Q_LSB/ideal.node_capacitance(end), why);
end
fprintf('Chen 2018 (p. 123): about %.0f LSB before his calibration, -1 LSB after.\n', s_os_raw);

w      = chosen.weights;
errors = errors_per_decision(w, settle_left, s_limit(2), values);
fprintf('\nchosen list at its limit, every step %.1f tau [LSB]\n', n_set);
fprintf('decision  tolerance  mismatch  settling  offset  margin left\n');
for k = 1 : numel(errors.tolerance)
    if errors.tolerance(k) > 0
        left = sprintf('%8.2f', errors.tolerance(k) - errors.need(k));
    else
        left = sprintf('%8.3f to the output (at most %.1f)', abs(errors.offset(k)) + errors.settling(k), last_err);
    end
    fprintf('%6d  %9.2f  %8.2f  %8.3f  %6.2f  %s\n', k, errors.tolerance(k), errors.mismatch(k), ...
            errors.settling(k), errors.offset(k), left);
end
fprintf('reach %g LSB, needed %.1f (512 + mismatch at decision 1 + |s|)\n', errors.reach, errors.reach_needed);


%% 3) Many chips: at the limit, and at twice the limit
% The allowed error is the one at the limit, for both runs.
allow = w(end)/2 + max(errors.need(errors.tolerance == 0)) + 0.03;   % + one ramp step
beyond = zeros(1, 2);
offsets = [s_limit(2), 2*s_limit(2)];
for i = 1 : 2
    largest_error = random_chips_on_a_ramp(w, settle_left, offsets(i), 100, 7);
    beyond(i) = sum(largest_error > allow);
    fprintf('output offset %5.2f LSB: largest error %.2f LSB (allowed %.2f), chips beyond: %d of 100\n', ...
            offsets(i), max(largest_error), allow, beyond(i));
end
if beyond(1) <= 1
    disp('CHECK OK: chips at the limit convert right')
else
    disp('CHECK FAILED: chips at the limit go wrong')
end
disp('(At twice the limit chips are expected to go wrong.)')

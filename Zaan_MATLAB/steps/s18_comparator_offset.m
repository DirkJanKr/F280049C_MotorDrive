%% ========================================================================
%  STEP 18 of 21   HOW MUCH OFFSET MAY THE COMPARATOR HAVE?
%  (old name: step 7f)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 17 spent the leftover tolerance on settling. The same leftover can
%    instead absorb comparator offset. This step asks how much offset the
%    weights can take, first for plain binary (Rabuske 4.6), then for the
%    standard list.
%
%  THE QUESTION
%    How large may the comparator offset v_os be (after its own
%    calibration) with binary weights, and with the standard list?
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
%
%  HOW WE GOT HERE
%    20 Nov  this step (old 7f), checked against Rabuske.
%    23 Nov  you: background offset calibration as Chen 2018 (an extra
%            comparison and a charge pump). After it 1 mV is left (A, step 10).
%     7 Dec  now run on the standard list of step 12.
%
%  HAND CHECK (do this on paper, public stand-ins)
%    v_os = 1 mV:  2 C_DAC = 4.48 pF,  Q_LSB = 4.375 fC
%    e_1 = 1e-3 V x 4.48e-12 F / 4.375e-15 C = 1.02 LSB
%    Rabuske: 1 mV / (1 x 0.977 mV) = 1.02 LSB. The same number.
%    15 mV would be 15.4 LSB at decision 1.
%
%  A WARNING ABOUT SECTION 2
%    The limit there only looks at the tolerance of each decision. It does
%    not check that the steps still reach beyond full scale with the larger
%    offset (the reach check of step 12). So the limit may be too kind.
%
%  THE VALUES THIS STEP USES
%    weights standard_weights.m (D); n_set 7.6 tau (U); 100 chips, seed 7.
%
%  WHAT YOU SHOULD SEE
%    1) binary: measured worst DNL equals Rabuske's formula; codes go
%       missing above about 1 mV.
%    2) the standard list: a table of offset room per decision and the
%       largest offset allowed.
%    3) chips at that limit convert right; at 15 mV they do not.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    How far the offset calibration must bring v_os down.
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


%% 2) The standard list: the largest offset the tolerances allow
% need = mismatch + offset + settling (step 10). Raise v_os until one
% decision with tolerance runs out.
chosen = standard_weights();
w      = chosen.weights;
v_ok   = 0;
for v = 0 : 0.01e-3 : 30e-3
    errors = errors_per_decision(w, settle_left, v);
    has_tolerance = errors.tolerance > 0;
    if all(errors.need(has_tolerance) <= errors.tolerance(has_tolerance))
        v_ok = v;
    else
        break
    end
end
errors    = errors_per_decision(w, settle_left, v_ok);
errors_15 = errors_per_decision(w, settle_left, 15e-3);
fprintf('\nweights %s, every step %.1f tau\n', num2str(w), n_set);
fprintf('decision  tolerance  mismatch  settling  offset room  offset at 15 mV [LSB]\n');
for k = 1 : numel(errors.tolerance)
    room = errors.tolerance(k) - errors.mismatch(k) - errors.settling(k);
    fprintf('%6d  %9.2f  %8.2f  %8.2f  %10.2f  %10.2f\n', k, errors.tolerance(k), errors.mismatch(k), ...
            errors.settling(k), room, errors_15.offset(k));
end
fprintf('largest offset allowed: %.2f mV  (= %.2f x alpha V_LSB)\n', v_ok*1e3, v_ok/(alpha*V_LSB));


%% 3) Many chips: at the limit, and at 15 mV
for v_offset = [v_ok, 15e-3]
    errors = errors_per_decision(w, settle_left, v_offset);
    allow  = w(end)/2 + max(errors.need(errors.tolerance == 0)) + 0.03;
    largest_error = random_chips_on_a_ramp(w, settle_left, v_offset, 100, 7);
    fprintf('v_os %.2f mV: largest error %.2f LSB (allowed %.2f), chips beyond: %d of 100\n', ...
            v_offset*1e3, max(largest_error), allow, sum(largest_error > allow));
end

%% ========================================================================
%  STEP 19 of 21   PLATE PARASITICS: HOW LARGE, HOW UNBALANCED MAY THEY BE?
%  (old name: step 7g)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Steps 12 to 18 used ideal step capacitors between the nodes. A real
%    capacitor also has a parasitic capacitance to ground on each plate.
%    This step asks what that does to the conversion (Rabuske 4.5).
%
%  THE QUESTION
%    How large may the plate parasitics be, and how unequal, before the
%    conversion suffers, with nominal weights and after calibration?
%
%  THE STORY (follow the charge)
%    A step capacitor floats: after precharge, plate a holds +C V_REF and
%    plate b holds -C V_REF. The SAR connects it straight (a to N, b to P) or
%    crossed. Each plate drags its own parasitic C_pa or C_pb along, and that
%    parasitic holds charge to ground, not between the nodes.
%      - Balanced (C_pa = C_pb): both nodes get the same extra capacitance,
%        whichever way the step is connected. The difference charge is not
%        disturbed; only the node grows a bit, so the gain changes slightly
%        (Rabuske eq. 4.17: no linearity error).
%      - Unbalanced: which node gets the larger parasitic depends on the
%        decision. P and N are no longer equal, common-mode charge leaks into
%        the difference, and the error depends on the code: nonlinearity.
%    MIM is unbalanced by nature (the bottom plate is close to the
%    substrate); layouts split every step into two halves mounted opposite
%    ways. Our CDAC is MOM (decided 27 Nov): interleaved fingers at the same
%    height, so both plates see about the same parasitic (Chen 2018, p. 113):
%    u near 0. The MIM split still matters for the memory cells. The grid
%    below keeps large u to show the cost if a step were unbalanced after all.
%    Symbols (as Rabuske Fig. 4.10):
%      p = average plate parasitic / C of that step       (C_p / C_0)
%      u = (C_pa - C_pb) / average                         (0 .. 2)
%    Rabuske, binary up to 10 bit: less than 0.2 bit ENOB lost whenever
%    p < 0.2, at any unbalance.
%
%  THE MODEL
%    Single-ended: a P node and an N node, every plate with its parasitic.
%    At every decision the two node voltages follow from charge conservation
%    on each node: two equations, two unknowns (section 2 solves them).
%
%  HOW WE GOT HERE
%    22 Nov  this step (old 7g). Result then: no nonlinearity worth
%            mentioning; the parasitics change the GAIN (fixed by trimming
%            V_REF, which is external).
%    27 Nov  CDAC in MOM, so u near 0.
%     7 Dec  now run on the standard list of step 12.
%     8 Dec  now run on the chosen list of step 12b.
%
%  A CONTRADICTION TO FLAG
%    V_CM = 0.6 V here (A). The switch remark of step 16 (8 Dec) assumed the
%    node near 0.9 V. Both are assumptions; the real common mode is not set.
%    A lower V_CM helps the switches but changes the gain found here.
%
%  HAND CHECK
%    Balanced, p = 0.1: the last node gets 0.1 x C_DAC = 0.22 pF extra on
%    each side. Only the gain changes, by a few percent.
%    Fully unbalanced (u = 2): plate a carries 2 p C, plate b none. The
%    decisions decide which node gets it, so the nodes differ by up to p C_DAC.
%
%  THE VALUES THIS STEP USES
%    weights chosen_weights.m (D); ideal capacitors; V_CM 0.6 V (A).
%
%  WHAT YOU SHOULD SEE
%    A table over p and u. Small ENOB loss everywhere (nominal and
%    calibrated); what changes is the input per code (the gain) and, for
%    large unbalance, range lost or codes unused at the ends.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    The parasitics are a gain question, not a linearity question.
%  ========================================================================

clear; close all; clc;
zaan_constants;
C_TH  = N_ch * C_M;                       % memory capacitance per side [F]
Q_LSB = C_TH * V_FS / 2^N_bits;
V_REF = alpha * V_FS / 2;
V_CM  = 0.6;                              % input common mode [V]                 A
chosen = chosen_weights();
w     = chosen.weights;
n     = numel(w);
C_k   = w * Q_LSB / (2 * V_REF);          % ideal step capacitors [F]
x_diff = (-511 : 0.05 : 511) * Q_LSB;     % differential input charge [C]
ideal_rms = 1/sqrt(12) * w(end);          % rms error of the ideal conversion [LSB]

p_list = [0.02 0.05 0.1 0.2 0.5];
u_list = [0 1 1.5 2 -2];                  % u < 0: the large parasitic on plate b instead

fprintf('    p      u   max err nominal  ENOB lost  max err calibrated  ENOB lost  input per code  range lost  bits lost to unused codes\n');
for p = p_list
  for u = u_list

    %% 1) Every plate with its parasitic
    C_pa = p * C_k * (1 + u/2);           % plate a: precharged to V_REF   (A: the bottom plate)
    C_pb = p * C_k * (1 - u/2);           % plate b: precharged to 0

    % Node charges after sampling [C]
    Q_P = C_TH * (V_CM + x_diff/(2*C_TH));
    Q_N = C_TH * (V_CM - x_diff/(2*C_TH));

    % Parasitics collected on P and on N so far, and the capacitance between them
    Cpar_P = zeros(size(x_diff));
    Cpar_N = zeros(size(x_diff));
    C_between = 0;
    decisions = zeros(n+1, numel(x_diff));

    %% 2) The conversion, decision by decision
    for k = 1 : n+1
        % Solve the two node voltages (charge conservation on P and on N).
        a11 = C_TH + Cpar_P + C_between;
        a22 = C_TH + Cpar_N + C_between;
        determinant = a11 .* a22 - C_between^2;
        V_P = (a22 .* Q_P + C_between * Q_N) ./ determinant;
        V_N = (a11 .* Q_N + C_between * Q_P) ./ determinant;

        % The decision
        s = ones(size(V_P));
        s(V_P < V_N) = -1;
        decisions(k, :) = s;
        if k > n
            break                          % the last decision: no step after it
        end

        % Connect step k. P too high (s = +1): plate b (-) to P, plate a (+) to N.
        q_a = (C_k(k) + C_pa(k)) * V_REF;  % charge on plate a (with its parasitic)
        q_b = -C_k(k) * V_REF;             % charge on plate b
        up  = (s > 0);                     % 1 where P was too high, 0 elsewhere
        Q_P = Q_P + up .* q_b + (1 - up) .* q_a;
        Q_N = Q_N + up .* q_a + (1 - up) .* q_b;
        Cpar_P = Cpar_P + up .* C_pb(k) + (1 - up) .* C_pa(k);
        Cpar_N = Cpar_N + up .* C_pa(k) + (1 - up) .* C_pb(k);
        C_between = C_between + C_k(k);
    end

    %% 3) Read the decisions: nominal weights, and calibrated weights
    x = x_diff / Q_LSB;                             % input [LSB]
    y_nominal = [w, w(end)/2] * decisions;          % nominal output [LSB]
    % Inputs beyond the reach of the steps saturate (overrange used up):
    % count them apart, measure errors only where the converter still reaches.
    reaches = abs(y_nominal) < sum(w) - 2;
    reach_percent = 100 * mean(reaches);            % share of the input range converted [%]
    x = x(reaches);
    y_nominal = y_nominal(reaches);
    decisions = decisions(:, reaches);

    % Calibration: the weights that fit the ramp best (least squares).
    % pinv instead of \ because some decisions move together on a clean ramp.
    A = [decisions', ones(numel(x), 1)];
    weights_calibrated = pinv(A) * x';
    y_calibrated = (A * weights_calibrated)';

    % Remove gain and offset from the nominal output (a straight-line fit).
    line_fit = polyfit(x, y_nominal, 1);
    error_nominal = y_nominal - polyval(line_fit, x);
    % The parasitics make every step a bit larger (plate a brings C_pa V_REF
    % along), so one code covers more input: a gain change, not an error.
    % Errors are therefore measured in the converter's OWN code size.
    gain = line_fit(1);
    error_calibrated = (y_calibrated - x) * gain;

    fprintf('%5.2f  %5.1f  %10.2f LSB  %7.2f bit  %12.2f LSB  %7.2f bit  %10.3f  %9.1f %%  %10.2f bit\n', p, u, ...
            max(abs(error_nominal)), log2(std(error_nominal)/ideal_rms), ...
            max(abs(error_calibrated)), log2(std(error_calibrated)/ideal_rms), ...
            1/gain, 100 - reach_percent, max(0, log2(1/gain)));
  end
end

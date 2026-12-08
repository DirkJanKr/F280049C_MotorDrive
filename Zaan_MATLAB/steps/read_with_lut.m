function output_lsb = read_with_lut(decisions, LUT, q_out, N_out, Q_LSB)
% READ_WITH_LUT  Turn the decisions into an output code, the way the chip will.
%
% Used by step 21.
%   1. Every decision (+1 or -1) times its weight in the LUT, plus the LUT's
%      last entry (an offset), added up: the calibrated sum [C].
%   2. Rounded DOWN to an output code of size q_out (N_out bits). This is
%      the second quantisation. floor, not round: at 12 bit the nominal sums
%      sit exactly on a rounding tie, and round() breaks ties away from zero,
%      differently for negative and positive values.
%   3. Clamped to the code range, then the middle of the code, in LSB.

n_inputs   = size(decisions, 2);
sum_charge = ([decisions', ones(n_inputs, 1)] * LUT)';   % decisions times the LUT [C]
code = floor(sum_charge / q_out + 1e-9);                 % round down to an output code
code = max(code, -2^(N_out-1));                          % clamp at the bottom
code = min(code, 2^(N_out-1) - 1);                       % clamp at the top
output_lsb = (code + 0.5) * q_out / Q_LSB;               % the middle of the code [LSB]
end

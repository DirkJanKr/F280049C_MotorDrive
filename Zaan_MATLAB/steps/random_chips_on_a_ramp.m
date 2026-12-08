function [largest_error, real_weights] = random_chips_on_a_ramp(weights, settle_left, output_offset, n_chips, seed)
% RANDOM_CHIPS_ON_A_RAMP   Many random chips convert a slow ramp; how far
%                          off is each chip at its worst? (steps 12 to 18)
%
% THE IDEA
%   A rule on paper is only worth something if real chips obey it. So we
%   make many chips. Every chip gets its own capacitor errors (the spread of
%   step 08), converts a slow ramp over the whole input range, and is read
%   with its own real weights (a perfect calibration). For every chip we
%   keep its largest error |output - input|.
%   The comparator offset shifts the whole output by a constant; that shift
%   is removed (calibration takes it out), only what is left counts.
%
% INPUTS
%   weights          step sizes in LSB, largest first
%   settle_left      part of a step still missing at the next decision
%   output_offset    output offset s left after calibration [LSB]
%   n_chips          how many chips
%   seed             start of the random numbers (the same seed gives the
%                    same chips every run)
% OUTPUTS
%   largest_error    the largest error of every chip [LSB], one per chip
%   real_weights     the real step sizes of every chip [LSB], one row per chip

alpha = [];              % MATLAB detail: see errors_per_decision.m
zaan_constants;

rng(seed, 'twister');    % the same random chips every time for this seed

n_steps      = numel(weights);
Q_LSB        = N_ch * C_M * V_FS / 2^N_bits;
V_REF        = alpha * V_FS / 2;
lsb_per_unit = 2 * C_u * V_REF / Q_LSB;
sigma_unit   = A_C / sqrt(C_u * 1e15);

% The relative spread of every step: whole units average out, a halving
% step keeps the spread of one unit (as in errors_per_decision.m).
sigma_relative = zeros(1, n_steps);
for k = 1 : n_steps
    units = weights(k) / lsb_per_unit;
    if units >= 1
        sigma_relative(k) = sigma_unit / sqrt(units);
    else
        sigma_relative(k) = sigma_unit;
    end
end

% The node at every decision. The offset charge is v_os * C_node, with
% v_os = s Q_LSB / C_end (the output offset s written as a voltage).
ideal = errors_per_decision(weights, 0, 0);
node_capacitance = ideal.node_capacitance;
v_offset = output_offset * Q_LSB / node_capacitance(end);   % [V]

% A slow ramp over the whole input range, in steps of 0.03 LSB [C].
ramp = (-(2^(N_bits-1)) + 0.5 : 0.03 : 2^(N_bits-1) - 0.5) * Q_LSB;

largest_error = zeros(1, n_chips);
real_weights  = zeros(n_chips, n_steps);

for chip = 1 : n_chips
    % This chip's real steps: every step a little off, randomly.
    Q_real = weights * Q_LSB .* (1 + sigma_relative .* randn(1, n_steps));
    real_weights(chip, :) = Q_real / Q_LSB;

    % Convert the ramp with offset and settling switched on, read with the
    % chip's own real weights (ideal_setup reads with the real charges).
    setup = ideal_setup(Q_real);
    setup.offset_charge = v_offset * node_capacitance;
    setup.settle_left   = settle_left;
    output = one_conversion(ramp, setup);

    % The error in LSB. The offset shifts everything by one constant: remove
    % the average error first, then take the largest that is left.
    error_LSB = (output - ramp) / Q_LSB;
    largest_error(chip) = max(abs(error_LSB - mean(error_LSB)));
end
end

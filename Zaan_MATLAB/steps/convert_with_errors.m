function decisions = convert_with_errors(input_charge, chip, noisy)
% CONVERT_WITH_ERRORS  One conversion with every error of the story on.
%
% Used by step 21. It is one_conversion.m with the errors of one chip:
%   chip.Q_real       the real step charges of this chip (mismatch)    [C]
%   chip.C_node       the node at every decision                       [F]
%   chip.output_offset  output offset s after calibration              [LSB]
%   chip.v_n          comparator noise                                 [V rms]
%   chip.q_mem        memory cell kT/C on the input (step 03)          [C rms]
%   chip.q_pre        CDAC kT/C per step (step 20)                     [C rms]
%   chip.settle_left  part of every step still missing (e^(-7.6))
%   chip.errors_on    1: all errors on; 0: the ideal check
% noisy = 1 switches the random noise on; 0 gives a clean conversion (for
% the slow ramp that measures DNL and INL).
%
% The memory noise is drawn FIRST, then one_conversion draws its own.
% Keep that order: it keeps the random numbers the same as before.

on = chip.errors_on;

% Memory cell kT/C: a random error on the input charge.
input_noise = noisy * on * chip.q_mem * randn(size(input_charge));

setup.step_charge     = chip.Q_real;
setup.read_weight     = chip.Q_real;
setup.noise_charge    = noisy * on * chip.v_n * chip.C_node;   % comparator noise as charge
v_offset = chip.output_offset * chip.Q_LSB / chip.C_node(end);   % s as the comparator's voltage [V]
setup.offset_charge   = on * v_offset * chip.C_node;           % comparator offset as charge
setup.settle_left     = on * chip.settle_left;
setup.precharge_noise = noisy * on * chip.q_pre;

[output, decisions] = one_conversion(input_charge + input_noise, setup);
end

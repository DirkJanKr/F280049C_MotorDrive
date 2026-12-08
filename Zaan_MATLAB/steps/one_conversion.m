function [output, decisions] = one_conversion(input_charge, setup)
% ONE_CONVERSION   One charge-sharing SAR conversion, for many inputs at once
%
% HOW ONE CONVERSION WORKS (step 02 walks through it by hand)
%   left  = the charge still on the nodes; it starts at the input charge.
%   Decision k: the comparator looks at "left" and gives its sign, +1 or -1.
%   Step k is then connected straight or crossed, so "left" moves to zero:
%       left = left - sign * step_charge(k)
%   and the output adds the same step:  output = output + sign * read_weight(k).
%   After the last step the comparator decides once more, and the output
%   adds half the last step: the input lies in the middle of that interval.
%
% THE ERRORS (all off in ideal_setup; a step switches on what it studies)
%   offset_charge     added to what the comparator sees, at every decision
%   noise_charge      random, a new value at every decision
%   settle_left       the step before has not fully arrived when it looks
%   precharge_noise   kT/C noise: every step moves a slightly different charge
%
% INPUTS
%   input_charge   the input charge of every sample [C], a row of numbers
%   setup          the settings, see ideal_setup.m
% OUTPUTS
%   output         what the converter reports for every sample [C]
%   decisions      every decision, +1 or -1: one row per decision, one
%                  column per sample (used for the calibration in step 21)
%
% Note: the random numbers are drawn at every decision even when a noise is
% zero. That keeps the same random numbers in every step, so results can be
% compared between steps and between runs.

n_steps  = numel(setup.step_charge);
n_inputs = numel(input_charge);

% The settling part: one value for every step, or the same for all.
if numel(setup.settle_left) == 1
    settle_left = setup.settle_left * ones(1, n_steps);
else
    settle_left = setup.settle_left;
end

left          = input_charge;                 % charge still on the nodes
output        = zeros(size(input_charge));    % what the converter reports
previous_sign = zeros(size(input_charge));    % the decision before
decisions     = zeros(n_steps + 1, n_inputs);

for k = 1 : n_steps + 1

    % What the comparator sees: the charge left, plus its offset and noise.
    seen = left + setup.offset_charge(k) + setup.noise_charge(k) * randn(size(input_charge));

    % The step before has not fully arrived: part of it is still missing.
    if k > 1
        still_missing = settle_left(k-1) * previous_sign * setup.step_charge(k-1);
        seen = seen + still_missing;
    end

    % The decision: +1 where it sees zero or more, -1 where it sees less.
    sign_k = ones(size(seen));
    sign_k(seen < 0) = -1;
    decisions(k, :) = sign_k;

    if k <= n_steps
        % Connect step k. Its charge has a little kT/C noise of its own.
        charge_k = setup.step_charge(k) + setup.precharge_noise(k) * randn(size(input_charge));
        left     = left - sign_k .* charge_k;
        output   = output + sign_k * setup.read_weight(k);
        previous_sign = sign_k;
    else
        % The last decision: no step after it. The input lies in the middle
        % of the last interval, so add half the last step.
        output = output + sign_k * setup.read_weight(n_steps) / 2;
    end
end
end

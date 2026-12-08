function errors = errors_per_decision(weights, settle_left, output_offset, values)
% ERRORS_PER_DECISION   The tolerance of every decision, and the fixed errors
%                       it must absorb (the rule of step 10)
%
% THE IDEA (step 10 tells the full story)
%   Every decision k has a tolerance t_k (step 09). Three FIXED errors move
%   what the comparator sees, and together they must fit inside t_k:
%     mismatch  the steps are not exactly their design size. At decision k,
%               step k and all later steps can be off: 3 sigma of their
%               errors, added in power (they are independent of each other).
%     offset    the comparator offset is a charge v_os * C_node, and the node
%               grows with every step. We give it as the OUTPUT offset s [LSB]
%               (what papers measure): the whole output shifts by
%                   s = v_os C_end / Q_LSB
%               and at decision k the part
%                   s (C_end - C_node,k) / C_end
%               differs from the last decision and uses tolerance.
%     settling  the step before has not fully arrived yet: the part
%               settle_left * w(k-1) is still missing.
%   need_k = mismatch + offset + settling      (added: step 15 proves why)
%   The shift s itself uses RANGE: the steps must reach
%       full scale + mismatch of all steps + s
%   (errors.reach and errors.reach_needed below; checked in list_carries.m).
%
% INPUTS
%   weights          step sizes in LSB, largest first (n steps, n + 1 decisions)
%   settle_left      part of a step still missing at the next decision,
%                    e^(-number of tau); one number for every step, or one per step
%   output_offset    output offset s left after calibration [LSB]
%   values           (optional) the constants from design_values.m; only the
%                    search of step 12b passes them, to be fast
%
% OUTPUT: a struct ("errors"), one value per decision:
%   errors.tolerance          t_k [LSB]
%   errors.mismatch           3 sigma of this step and all later ones [LSB]
%   errors.offset             offset error [LSB]
%   errors.settling           unsettled part of the step before [LSB]
%   errors.need               mismatch + offset + settling [LSB]
%   errors.node_capacitance   the node at every decision [F]
% and for the whole list:
%   errors.reach              how far the steps reach: sum + last step [LSB]
%   errors.reach_needed       full scale + mismatch of all steps + s [LSB]
%
% MATLAB DETAIL: MATLAB has a built-in function alpha(); design_values.m
% names alpha as a variable first, so the constants can fill it.

if nargin < 4
    values = design_values();
end

n_steps = numel(weights);

% The spread of every step [LSB]. Whole units average out (1/sqrt(units));
% a step below one unit is one unit with part of its charge: its spread is
% that of one unit.
sigma_step = zeros(1, n_steps);
for k = 1 : n_steps
    units = weights(k) / values.lsb_per_unit;
    if units >= 1
        sigma_step(k) = values.sigma_unit / sqrt(units) * weights(k);
    else
        sigma_step(k) = values.sigma_unit * weights(k);
    end
end

% The node at every decision: the memory capacitance plus both plates of
% every step joined so far (a halving step still uses one whole unit).
node_capacitance    = zeros(1, n_steps + 1);
node_capacitance(1) = values.C_TH;
added = 0;
for k = 1 : n_steps
    units = weights(k) / values.lsb_per_unit;
    added = added + 2 * max(units, 1) * values.C_u;
    node_capacitance(k+1) = values.C_TH + added;
end
C_end = node_capacitance(end);

tolerance = tolerance_per_decision(weights);
mismatch  = zeros(1, n_steps + 1);
offset    = zeros(1, n_steps + 1);
settling  = zeros(1, n_steps + 1);
for k = 1 : n_steps + 1
    if k <= n_steps
        mismatch(k) = 3 * sqrt(sum(sigma_step(k:end).^2));
    end
    offset(k) = output_offset * (C_end - node_capacitance(k)) / C_end;
    if k >= 2
        if numel(settle_left) == 1
            part = settle_left;            % the same for every step
        else
            part = settle_left(k-1);       % one value per step
        end
        settling(k) = part * weights(k-1);
    end
end

errors.tolerance        = tolerance;
errors.mismatch         = mismatch;
errors.offset           = offset;
errors.settling         = settling;
errors.need             = mismatch + abs(offset) + settling;   % the offset can push either way
errors.node_capacitance = node_capacitance;
errors.reach            = sum(weights) + weights(end);
errors.reach_needed     = values.full_scale + mismatch(1) + abs(output_offset);
end

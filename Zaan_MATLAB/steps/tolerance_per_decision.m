function tolerance = tolerance_per_decision(weights)
% TOLERANCE_PER_DECISION   How big a mistake each decision may make (step 09)
%
% THE IDEA
%   At decision k the converter adds or subtracts step k. If that decision
%   goes the wrong way, the later steps must walk back. They can reach
%       (sum of the later steps) + (last step)
%   and of that, w_k is needed just to undo the wrong step. What is left over
%   is the tolerance:
%       t_k = (sum of the later steps) + (last step) - w_k
%   The last step counts twice: once as a step, and once because the final
%   comparison still sorts the input into one of two intervals of that size.
%   Step 09 proves: a mistake at decision k is repaired if it is at most t_k.
%
% INPUT    weights     the step sizes in LSB, largest first (n steps)
% OUTPUT   tolerance   one value per decision (n + 1 decisions) in LSB;
%                      the last decision has no later steps, so its t is 0

n_steps   = numel(weights);
tolerance = zeros(1, n_steps + 1);

for k = 1 : n_steps
    later_steps  = weights(k+1 : end);
    tolerance(k) = sum(later_steps) + weights(end) - weights(k);
end
end

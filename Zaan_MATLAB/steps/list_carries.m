function [ok, limited_by] = list_carries(weights, settle_left, output_offset, values)
% LIST_CARRIES   Does this weight list cope with this output offset?
%
% Three conditions (steps 09, 10 and 12):
%   1. every decision with tolerance keeps d_margin free after its need
%      (mismatch + offset + settling), and no tolerance is negative;
%   2. every decision without tolerance (the last ones) passes at most
%      last_err of offset + settling to the output (their mismatch is read
%      away by the calibration);
%   3. the range: the steps reach full scale + mismatch of all steps + the
%      offset shift s. (Until 8 Dec this check used only the offset of
%      decision 1, about half of s: too kind.)
% OUTPUTS
%   ok           true if all three hold
%   limited_by   text: which condition fails first ('' if none)

if nargin < 4
    values = design_values();
end
errors = errors_per_decision(weights, settle_left, output_offset, values);
ok = true;
limited_by = '';

for k = 1 : numel(errors.tolerance)
    t = errors.tolerance(k);
    if t < -1e-9
        ok = false;  limited_by = sprintf('decision %d (negative tolerance)', k);  return
    elseif t > 1e-9
        if t - errors.need(k) < values.d_margin - 1e-9
            ok = false;  limited_by = sprintf('decision %d', k);  return
        end
    else
        if abs(errors.offset(k)) + errors.settling(k) > values.last_err
            ok = false;  limited_by = sprintf('decision %d (to the output)', k);  return
        end
    end
end

if errors.reach < errors.reach_needed
    ok = false;  limited_by = 'the range';
end
end

function [s_max, limited_by] = largest_output_offset(weights, settle_left, values)
% LARGEST_OUTPUT_OFFSET   The largest output offset s [LSB] a weight list copes with
%
% Raise s in steps of 0.01 LSB until list_carries.m says no. That s is the
% buffer of the list for the comparator offset (steps 12, 12b, 18).
% limited_by tells what stops it: the range, or a decision.

if nargin < 3
    values = design_values();
end
s_max = 0;
limited_by = '';
if ~list_carries(weights, settle_left, 0, values)
    s_max = NaN;  limited_by = 'fails already without offset';  return
end
while s_max < 100
    [ok, why] = list_carries(weights, settle_left, s_max + 0.01, values);
    if ~ok
        limited_by = why;
        return
    end
    s_max = s_max + 0.01;
end
end

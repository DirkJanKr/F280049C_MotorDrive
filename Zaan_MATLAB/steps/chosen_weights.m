function result = chosen_weights()
% CHOSEN_WEIGHTS   The weight list we use (you, 8 Dec): the list that copes
%                  with the largest comparator offset (step 12b)
%
% THE IDEA (step 12b tells the full story)
%   The number of decisions is fixed by time (N_dec, step 11), so the
%   redundancy is a fixed budget. The certain error, capacitor mismatch at
%   the worst-case coefficient, must be covered at every decision. What is
%   left is a buffer for the errors we do not know yet. The largest of those
%   is the comparator offset that stays after calibration. So we look for the
%   list that copes with the largest comparator offset, with every step
%   settling n_set = 7.6 tau.
%
% THE SEARCH, IN FIVE MOVES
%   1. Start at the bottom with the halving tail (halving_tail.m).
%   2. Build upwards, one step at a time. Every new step is the LARGEST whole
%      number of unit capacitors for which every decision so far still keeps
%      its margin. Larger steps below give more reach with the same number
%      of decisions, and they never take tolerance away from the decisions
%      above them.
%   3. With N_dec - 1 steps, check the range: do the steps reach full scale
%      + mismatch + the offset shift?
%   4. Find the largest offset for which moves 1 to 3 still work, by
%      bisection: try the middle of an interval, keep the half that holds the
%      answer, 20 times.
%   5. Tie-breaker: several lists cope with that offset. Take the one with
%      the least capacitance: make the top step as small as that offset
%      allows (when it reaches the second step, the second step shrinks).
%      Same buffer, less area and power, and decision 1, which has the
%      largest errors, gets the most tolerance.
%   Lists are compared by the comparator's offset VOLTAGE, because that is
%   what the comparator and its calibration set. The output offset s of a
%   list follows from it: s = v_os C_end / Q_LSB, so a larger CDAC turns the
%   same voltage into more LSB, and comparing lists by s would reward a
%   larger CDAC. For one list, s and the voltage go up together.
%   During the search the offset is held as the comparator's own voltage:
%   a half-built list (only the bottom steps) does not know the final node
%   yet, but the voltage is the same for every list. The result is given as
%   output offset s [LSB].
%   The list does not depend on the design value s_os: it is the list with
%   the largest buffer. Step 12b checks that s_os and Chen's numbers fit.
%   Good when settling is small (7.6 tau). With much shorter settling, the
%   "largest step" of move 2 can block the step above it, and this search
%   can miss lists (step 12b, note). It is not proven to be the best list.
%
% OUTPUT: a struct ("result")
%   result.weights         the list, largest first [LSB]
%   result.largest_offset  the largest output offset it copes with [LSB]
%   result.largest_offset_mV  the same as the comparator's voltage [mV]
%   result.limited_by      what limits that offset (the range or a decision)
%   result.tail            the halving tail it starts from [LSB]

values      = design_values();
settle_left = exp(-values.n_set);
tail        = halving_tail(values.lsb_per_unit);
n_steps     = values.N_dec - 1;

% Move 4: bisection on the comparator offset voltage [V]
v_low  = 0;                % copes (checked in the first round)
v_high = 0.05;             % far too much
best   = [];
for round = 1 : 20
    v_try = (v_low + v_high) / 2;
    w_try = build_from_bottom(tail, n_steps, settle_left, v_try, values);
    if numel(w_try) == n_steps && list_carries(w_try, settle_left, output_offset_of(w_try, v_try, values), values)
        v_low = v_try;     % it works: the answer is higher
        best  = w_try;
    else
        v_high = v_try;    % it fails: the answer is lower
    end
end
if isempty(best)
    error('chosen_weights: no list found with %d decisions', values.N_dec);
end

% Move 5: among the lists with this buffer, take the one with the least
% capacitance (less area and power, same offset). Make the top step one unit
% smaller at a time; when it would drop below the second step, make the second
% step smaller instead. Stop when the list no longer copes with the same
% comparator offset VOLTAGE. (Hold the voltage, not s: s = v_os C_end / Q_LSB,
% so a larger CDAC turns the same comparator offset into more LSB.)
% The top goes first because decision 1 has the largest errors: a smaller top
% step gives it more tolerance.
w = best;
while true
    smaller = w;
    smaller(1) = w(1) - values.lsb_per_unit;
    if smaller(1) < smaller(2)              % keep the list largest first
        smaller = w;
        smaller(2) = w(2) - values.lsb_per_unit;
        if smaller(2) < smaller(3)
            break
        end
    end
    if list_carries(smaller, settle_left, output_offset_of(smaller, v_low, values), values)
        w = smaller;
    else
        break
    end
end

[s_max, why] = largest_output_offset(w, settle_left, values);
result.weights        = w;
result.largest_offset = s_max;
result.limited_by     = why;
ideal = errors_per_decision(w, 0, 0, values);
result.largest_offset_mV = 1e3 * s_max * values.Q_LSB / ideal.node_capacitance(end);
result.tail           = tail;
end


function w = build_from_bottom(tail, n_steps, settle_left, v_offset, values)
% Moves 1 and 2: start with the tail, add the largest step that still fits,
% until there are n_steps steps (or nothing fits: then the list is short).
w = tail;
if ~keeps_margin(w, settle_left, v_offset, values)
    return
end
while numel(w) < n_steps
    largest = 0;
    units = max(1, ceil(w(1) / values.lsb_per_unit - 1e-9));   % at least as large as the step below
    while true
        candidate = units * values.lsb_per_unit;
        if keeps_margin([candidate, w], settle_left, v_offset, values)
            largest = candidate;      % fits: try one unit more
            units = units + 1;
        else
            break                     % does not fit: the one before was the largest
        end
    end
    if largest == 0
        return                        % nothing fits on top
    end
    w = [largest, w];
end
end


function ok = keeps_margin(w, settle_left, v_offset, values)
% Conditions 1 and 2 of list_carries.m (not the range) for a half-built list.
errors = errors_per_decision(w, settle_left, output_offset_of(w, v_offset, values), values);
ok = true;
for k = 1 : numel(errors.tolerance)
    t = errors.tolerance(k);
    if t < -1e-9
        ok = false;  return
    elseif t > 1e-9
        if t - errors.need(k) < values.d_margin - 1e-9
            ok = false;  return
        end
    elseif abs(errors.offset(k)) + errors.settling(k) > values.last_err
        ok = false;  return
    end
end
end


function s = output_offset_of(w, v_offset, values)
% The output offset [LSB] that the offset voltage v_offset gives with list w:
% s = v_os C_end / Q_LSB, with C_end the node at the last decision of w.
ideal = errors_per_decision(w, 0, 0, values);
s = v_offset * ideal.node_capacitance(end) / values.Q_LSB;
end

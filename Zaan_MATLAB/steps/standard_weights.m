function result = standard_weights()
% STANDARD_WEIGHTS   The weight list by the rule of step 12 (decided 7 Dec)
%
% THE RULE (step 12 explains every line and checks this function)
%   1. Binary steps 256, 128, ... down to one unit capacitor.
%   2. Below one unit: the halving tail (halving_tail.m). Its second 1 LSB
%      step is the first redundant step.
%   3. One binary step used twice: the smallest power of two that covers the
%      largest need of step 10 plus the decision margin. That is the second
%      redundant step.
%   Nothing is searched or optimised. Every step settles n_set = 7.6 tau.
%
% WHY A FUNCTION
%   Every step after step 12 needs the same list. Calling this function
%   gives the list that fits the values of today (zaan_constants.m and
%   zaan_local.m), so you never have to copy a list by hand.
%
% OUTPUT: a struct ("result")
%   result.binary          the binary steps down to one unit [LSB]
%   result.tail            the halving tail [LSB]
%   result.first_list      binary + tail [LSB]
%   result.first_need      what every decision of the first list needs [LSB]
%   result.repeated_step   the binary step used twice [LSB]
%   result.weights         the final list, largest first [LSB]
%   result.lsb_per_unit    LSB moved by one unit capacitor

alpha = [];              % MATLAB detail: see errors_per_decision.m
zaan_constants;

Q_LSB        = N_ch * C_M * V_FS / 2^N_bits;
V_REF        = alpha * V_FS / 2;
lsb_per_unit = 2 * C_u * V_REF / Q_LSB;
settle_left  = exp(-n_set);                  % every step settles 7.6 tau

% 1. Binary steps from 256 LSB down to one unit.
binary = [];
step   = 2^(N_bits - 2);                     % 256 LSB
while step >= lsb_per_unit
    binary = [binary, step];
    step   = step / 2;
end

% 2. The halving tail below one unit.
tail       = halving_tail(lsb_per_unit);
first_list = [binary, tail];

% 3. The largest need of the first list sets the repeated step.
first = errors_per_decision(first_list, settle_left, v_os);
repeated_step = 2^ceil(log2(max(first.need) + d_margin));

% Put the repeated step into the list, keep the list largest first.
weights = sort([first_list, repeated_step], 'descend');

result.binary        = binary;
result.tail          = tail;
result.first_list    = first_list;
result.first_need    = first.need;
result.repeated_step = repeated_step;
result.weights       = weights;
result.lsb_per_unit  = lsb_per_unit;
end

function tail = halving_tail(lsb_per_unit)
% HALVING_TAIL   The small steps below one unit capacitor (used in steps 08 and 12)
%
% WHAT IT DOES
%   One CDAC unit capacitor moves lsb_per_unit LSB (step 06). Steps smaller
%   than one unit are made by charge halving: one unit shares its charge with
%   an empty unit, so it keeps half; again, a quarter; and so on down to 1 LSB.
%   The last decision needs one more step of 1 LSB at the end.
%
% EXAMPLES
%   8 LSB per unit  ->  tail = [4 2 1 1]
%   4 LSB per unit  ->  tail = [2 1 1]
%   The second 1 LSB step is not needed by a binary converter: it is the
%   first redundant step (step 12), and it comes for free with the halving.
%
% INPUT    lsb_per_unit   LSB that one unit capacitor moves
% OUTPUT   tail           the small steps in LSB, largest first

% The unit is sized so that it moves a power of two LSB (A).
unit = 2^round(log2(lsb_per_unit));

if unit <= 1
    % A unit of 1 LSB or less: nothing to halve, just the last 1 LSB step.
    tail = 1;
    return
end

% Halve again and again until we reach 1 LSB.
tail  = [];
piece = unit;
while piece > 1
    piece = piece / 2;
    tail  = [tail, piece];
end

% One more 1 LSB step for the last decision.
tail = [tail, 1];
end

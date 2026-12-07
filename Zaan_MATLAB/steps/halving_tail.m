function tail = halving_tail(lsb_u)
% HALVING_TAIL  The steps below one unit capacitor, made by halving one unit (steps 5, 7b).
%   lsb_u  how many LSB one unit moves (2 C_u V_REF / Q_LSB)
%   tail   the small steps [LSB], largest first
% Halving one unit again and again gives lsb_u/2, lsb_u/4, ... 1; the last decision
% needs one more step of 1 LSB. Examples: 8 LSB per unit -> [4 2 1 1], 4 -> [2 1 1].
h = 2^round(log2(lsb_u));          % the unit is sized for a power of two (A)
if h <= 1, tail = 1; return, end
tail = [h ./ 2.^(1:log2(h)), 1];
end

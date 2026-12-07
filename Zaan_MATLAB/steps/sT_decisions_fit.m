%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   STEP T: HOW MANY DECISIONS FIT IN ONE FRAME AT THE SLOW CORNER?       %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% QUESTION
% One conversion must fit in one sample period. How many decisions fit, and
% how much time does the CDAC get to settle inside each decision?
%
% ANSWER
% Run it. With the public stand-ins (Wang's clock path) few decisions fit;
% with the own Cadence delays (zaan_local.m) the answer is N_dec. Numbers
% with the real values are in local_run.txt (NDA), not here.
%
% THE STORY
% 1. One frame lasts T = 1 / fs = 25 ns.
% 2. One decision is one round of the comparator clock CMP CLK:
%      t1  CMP CLK rises -> the comparator decides
%      t2  decision -> CMP CLK falls (clock gates, the orange path)
%      t3  the comparator resets
%      t4  reset done -> CMP CLK rises again (clock gates)
%    t_round = t1 + t2 + t3 + t4.
% 3. The CDAC runs INSIDE that round. The decision also starts the blue path:
%    t5 until the next CDAC switch closes; then the node settles. It must be
%    settled before CMP CLK rises again, so the settling gets the window
%      window = t2 + t3 + t4 - t5.
%    Shorter settling (redundancy) does not shorten the round: it only has to
%    fit the window. Every extra decision costs a whole round.
% 4. Fixed parts of the frame: the read (t_read), the node short (t_short),
%    a spare for slow decisions at the frame edge (t_spare), and one more
%    round for the offset comparison when it runs every conversion (Chen p. 118).
% 5. Fit:  t_read + t_short + t_spare + (N + 1) t_round <= T
%      ->  N = floor((T - t_read - t_short - t_spare) / t_round) - 1
% 6. The comparator: Li 2024 (the same double-tail as Chen), post-layout at tt,
%    times k_slow for the slow corner (A: it slows like the standard cells).
%
% HAND CHECK (round numbers, not ours)
% t_round = 2 ns, fixed parts 2 ns: (25 - 2) / 2 = 11.5 -> 11 rounds -> 10
% decisions + 1 offset comparison.
%
% WHAT THE CODE DOES
%   1) the round and the window at ss   2) the decisions that fit, schematic
%   and post-layout comparator   3) the same with the offset comparison only
%   during transmit   4) check against N_dec

clear; close all; clc;
zaan_constants;
T_frame = 1 / fs;

%% -----------------------------
% 1) One round and its window at the slow corner
% -----------------------------
t_fixed = t_read + t_short + t_spare;                 % fixed parts of the frame [s]
cmp = [t1_sch + t3_sch, t1_cmp + t3_cmp] * k_slow;    % comparator t1 + t3 at ss [s]: schematic, post-layout
t_round = cmp + t2_ss + t4_ss;                        % one decision [s]
window  = t2_ss + t3_cmp*k_slow + t4_ss - t5_ss;      % settling window, post-layout comparator [s]
fprintf('clock gates t2 + t4 = %.0f ps, comparator t1 + t3 = %.0f ps (schematic) / %.0f ps (post-layout)\n', ...
        (t2_ss + t4_ss)*1e12, cmp*1e12);
fprintf('one round: %.2f ns (schematic) / %.2f ns (post-layout); fixed parts %.2f ns\n', t_round*1e9, t_fixed*1e9);
fprintf('settling window t2 + t3 + t4 - t5 = %.0f ps\n\n', window*1e12);

%% -----------------------------
% 2) and 3) Which N fit
% -----------------------------
fprintf(' decisions   rounds   frame time [ns]: schematic   post-layout   (25 ns)\n');
for N = 10:14
    rounds = N + offset_every_conversion;
    tt = t_fixed + rounds * t_round;
    ok = {'no', 'fits'};
    fprintf('%9d %8d %19.2f %-5s %11.2f %-5s\n', N, rounds, tt(1)*1e9, ok{1 + (tt(1) <= T_frame)}, tt(2)*1e9, ok{1 + (tt(2) <= T_frame)});
end
N_fit  = floor((T_frame - t_fixed) / t_round(2)) - offset_every_conversion;
N_tx   = floor((T_frame - t_fixed) / t_round(2));     % offset comparison during transmit only
fprintf('\nmost decisions, post-layout comparator: %d  (with the offset comparison only during transmit: %d)\n', N_fit, N_tx);

%% -----------------------------
% 4) Check
% -----------------------------
if N_fit == N_dec
    fprintf('CHECK OK: N_dec = %d in the constants agrees\n', N_dec);
else
    fprintf('CHECK: N_dec = %d in the constants, this step finds %d (public stand-ins give fewer)\n', N_dec, N_fit);
end

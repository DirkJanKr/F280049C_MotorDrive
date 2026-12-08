%% ========================================================================
%  STEP 11 of 21   HOW MANY DECISIONS FIT IN ONE FRAME AT THE SLOW CORNER?
%  (old name: step T)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 10 tells how much error every decision must absorb. Redundancy
%    costs extra decisions, and every decision costs time. So before we
%    choose the weights (step 12) we must know how many decisions fit in
%    one sample period of 25 ns, and how much time the CDAC gets to settle
%    inside one decision.
%
%  THE QUESTION
%    How many decisions fit in 25 ns at the slow corner, and how long is
%    the settling window inside one decision?
%
%  THE STORY
%    1. One frame lasts 1 / fs = 25 ns.
%    2. One decision is one round of the comparator clock CMP CLK:
%         t1  CMP CLK rises -> the comparator decides
%         t2  decision -> CMP CLK falls        (clock gates: the orange path)
%         t3  the comparator resets
%         t4  reset done -> CMP CLK rises      (clock gates)
%       t_round = t1 + t2 + t3 + t4.
%    3. The CDAC settles INSIDE that round. The decision also starts the blue
%       path: after t5 the next CDAC switch closes, and the node settles. It
%       must be settled before CMP CLK rises again, so the settling gets
%           window = t2 + t3 + t4 - t5.
%       Note: t1 is not in the window. A slow decision makes the round
%       longer, but it does not take time from the settling.
%    4. Fixed parts of the frame: the read (t_read), the node short
%       (t_short), a spare for slow decisions (t_spare), and one extra round
%       for the offset comparison when it runs every conversion (Chen p. 118).
%    5. Fit:  t_read + t_short + t_spare + (N + 1) t_round <= 25 ns
%       ->    N = floor((25 ns - fixed parts) / t_round) - 1
%
%  HOW WE GOT HERE
%     1 Dec  timing plan (TIMING_PLAN.md): count what is in series in 25 ns.
%     2 Dec  Wang 2026 (TU Delft, same comparator as Chen): his "bit cycle"
%            leaves out the decision; his full loop is 2.15 ns post-layout.
%            With his clock gates 12 decisions did not fit.
%     3 Dec  the comparator from Li 2024 (same double-tail): t1 431 ps and t3
%            137 ps post-layout at tt, times k_slow for the slow corner (A).
%     2-7 Dec your own Cadence: the orange path (t2, t4) and the blue path
%            (t5 = bus + gate + DFF + driver) at ss 85 C (zaan_local.m).
%     7 Dec  meeting with Frowin: 12 decisions fit, 13 do not; 13 only if the
%            offset comparison runs during transmit instead of every
%            conversion.
%     8 Dec  your approach (section 5): fill the frame first, then make t1
%            and t5 as short as possible; the rest is the settling window.
%
%  THE VALUES THIS STEP USES (zaan_constants.m and zaan_local.m)
%    t1, t3     Li 2024 post-layout and schematic, tt              S
%    k_slow     how much slower ss is than tt (also for the comparator) D, A
%    t2, t4, t5 public: Wang x 1.4 (S x A); local: your Cadence ss  S
%    t_read 0.5 ns, t_short 0.39 ns, t_spare 1 ns                  A
%    offset comparison every conversion                            U (23 Nov)
%
%  WHAT YOU SHOULD SEE
%    Local values: 12 decisions fit (13 only with the offset comparison
%    during transmit); the window is in local_run.txt. Public stand-ins: only 6
%    fit, because Wang's clock gates are slow; the check then says so.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    N_dec (12 decisions) for step 12, and the settling window for step 16.
%  ========================================================================

clear; close all; clc;
zaan_constants;
T_frame = 1 / fs;                     % one frame [s] = 25 ns


%% 1) One round and its window at the slow corner
t_fixed = t_read + t_short + t_spare;                 % the fixed parts of the frame [s]

% The comparator, decide plus reset, at the slow corner: schematic and post-layout.
comparator_schematic = (t1_sch + t3_sch) * k_slow;    % [s]
comparator_layout    = (t1_cmp + t3_cmp) * k_slow;    % [s]

% One round = comparator + the two clock-gate delays.
round_schematic = comparator_schematic + t2_ss + t4_ss;
round_layout    = comparator_layout    + t2_ss + t4_ss;

% The settling window (post-layout comparator reset).
window = t2_ss + t3_cmp*k_slow + t4_ss - t5_ss;       % [s]

fprintf('clock gates t2 + t4 = %.0f ps, comparator t1 + t3 = %.0f ps (schematic) / %.0f ps (post-layout)\n', ...
        (t2_ss + t4_ss)*1e12, comparator_schematic*1e12, comparator_layout*1e12);
fprintf('one round: %.2f ns (schematic) / %.2f ns (post-layout); fixed parts %.2f ns\n', ...
        round_schematic*1e9, round_layout*1e9, t_fixed*1e9);
fprintf('settling window t2 + t3 + t4 - t5 = %.0f ps\n\n', window*1e12);


%% 2) and 3) Which numbers of decisions fit
% offset_every_conversion is true or false; as a number it is 1 or 0, so
% "N + offset_every_conversion" adds the extra round only when it is true.
fprintf(' decisions   rounds   frame time [ns]: schematic   post-layout   (25 ns)\n');
for N = 10 : 14
    rounds = N + offset_every_conversion;
    time_schematic = t_fixed + rounds * round_schematic;
    time_layout    = t_fixed + rounds * round_layout;
    verdict_schematic = 'no';
    if time_schematic <= T_frame
        verdict_schematic = 'fits';
    end
    verdict_layout = 'no';
    if time_layout <= T_frame
        verdict_layout = 'fits';
    end
    fprintf('%9d %8d %19.2f %-5s %11.2f %-5s\n', N, rounds, time_schematic*1e9, verdict_schematic, ...
            time_layout*1e9, verdict_layout);
end

N_fit = floor((T_frame - t_fixed) / round_layout) - offset_every_conversion;
N_tx  = floor((T_frame - t_fixed) / round_layout);     % offset comparison during transmit only
fprintf('\nmost decisions, post-layout comparator: %d  (with the offset comparison only during transmit: %d)\n', N_fit, N_tx);


%% 4) Check against N_dec in the constants
if N_fit == N_dec
    fprintf('CHECK OK: N_dec = %d in the constants agrees\n', N_dec);
else
    fprintf('CHECK: N_dec = %d in the constants, this step finds %d (public stand-ins give fewer)\n', N_dec, N_fit);
end


%% 5) Your approach of 8 Dec: fill the frame first, the rest is the window
% Fix the round so that N_dec decisions (+ the offset comparison) fill the
% frame exactly:
%     t_round = (25 ns - fixed parts) / (N_dec + 1)
% Then window = t2 + t3 + t4 - t5 = (t_round - t1) - t5. The clock gates and
% the reset only fill the round (a delay in the clock path can make them
% longer). So only two things decide the window: the comparator decision t1
% and the logic path t5. Every picosecond off t1 or t5 goes into the window.
% This is NOT used by the later steps yet: step 16 uses the window of
% section 1 (the circuit as it is now). Adding the delay is your decision.
t_round_frame   = (T_frame - t_fixed) / (N_dec + offset_every_conversion);
t1_slow         = t1_cmp * k_slow;
clock_path_now  = t2_ss + t3_cmp*k_slow + t4_ss;
clock_path_need = t_round_frame - t1_slow;
window_approach = t_round_frame - t1_slow - t5_ss;
fprintf('\nyour approach (8 Dec): %d decisions + %d fill the frame with a round of %.0f ps\n', ...
        N_dec, offset_every_conversion, t_round_frame*1e12);
fprintf('  window = round - t1 - t5 = %.0f - %.0f - %.0f = %.0f ps (now %.0f ps)\n', ...
        t_round_frame*1e12, t1_slow*1e12, t5_ss*1e12, window_approach*1e12, window*1e12);
if clock_path_need >= clock_path_now
    fprintf('  the clock path (t2 + t3 + t4) must be %.0f ps; it is %.0f ps: add %.0f ps of delay\n', ...
            clock_path_need*1e12, clock_path_now*1e12, (clock_path_need - clock_path_now)*1e12);
else
    fprintf('  the clock path (t2 + t3 + t4) would have to be %.0f ps but is already %.0f ps: %d decisions do not fit\n', ...
            clock_path_need*1e12, clock_path_now*1e12, N_dec);
end

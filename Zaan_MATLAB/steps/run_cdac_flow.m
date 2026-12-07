function run_cdac_flow
% RUN_CDAC_FLOW  Runs the CDAC steps in their design order and keeps the printout.
%   3   charge balance: V_REF, C_DAC, LSB per unit
%   5   binary from real capacitors: the DNL problem
%   6   how large a mistake redundancy can repair (tolerance)
%   7a  which errors every decision must absorb
%   T   how many decisions fit in 25 ns (gives N_dec)
%   7b  the weights when every step settles 7.6 tau (fits in N_dec?)
%   9a  R_on per step at 7.6 tau
%   9b  the redundancy left, and one shorter wait for all steps
%   (7b2, a wait per step, is parked: owner 7 Dec, simple model first)
%   7c, 7d, 7e  proofs: rule met, rule broken, errors added
%   7f  comparator offset limit
%   7g  plate parasitics
%   7h  noise sources
%   8   calibration and ENOB with the 10-bit rounding
% 7b prints the best list; put it in zaan_local.m as w_design and run again.
% The printout goes to local_run.txt (git-ignored: NDA-derived numbers).
% Each step runs in its own workspace, so the clear at its top cannot stop this loop.
steps = {'s3_charge_balance', 's5_cdac_mismatch', 's6_tolerance_rule', 's7a_errors_per_decision', ...
         'sT_decisions_fit', 's7b_design_weights', 's9a_switch_full_settling', 's9b_redundancy_left', 's7c_rule_met', ...
         's7d_rule_broken', 's7e_linear_vs_rss', 's7f_offset', 's7g_parasitics', ...
         's7h_noise_sources', 's8_calibration'};
diary off;
if exist('local_run.txt', 'file'), delete('local_run.txt'); end
diary('local_run.txt');
for i = 1:numel(steps)
    fprintf('\n=============== %s ===============\n', steps{i});
    run_one(steps{i});
end
diary off;
end

function run_one(name)
try
    eval(name);
catch err
    fprintf('STEP STOPPED: %s\n', err.message);   % the next steps still run
end
end

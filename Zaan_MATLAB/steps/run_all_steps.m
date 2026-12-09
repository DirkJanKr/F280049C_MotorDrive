function run_all_steps(first, last)
% RUN_ALL_STEPS  Runs the story, step 01 to step 21, and keeps the printout.
%
%   run_all_steps           all steps
%   run_all_steps(12)       step 12 to the end
%   run_all_steps(12, 15)   steps 12 to 15
%
% The printout goes to local_run.txt (git-ignored; since 9 Dec the values
% are in zaan_constants.m and not NDA). Figures are closed by every step.
% Each step runs inside its own little function (run_one below), so the
% "clear" at the top of a step cannot wipe out this loop. If a step stops
% with an error, the message is printed and the next steps still run.
%
% THE STORY IN ONE LIST
%   A. The specification and the input (what comes in)
%     01  the specification in charge
%     02  one ideal conversion
%     03  memory cell: kT/C noise
%     04  memory cell: gain tones from mismatch
%     05  memory cell: extra charge (offset tones)
%   B. The CDAC (how big, how noisy)
%     06  charge balance: V_REF, C_DAC, LSB per unit
%     07  the noise budget
%     08  binary from real capacitors: missing codes
%   C. Redundancy and the weights
%     09  how large a mistake redundancy can repair
%     10  which errors every decision must absorb
%     11  how many decisions fit in 25 ns
%     12  the weights (standard list)
%     12b the weights for the errors we do not know yet (the chosen list)
%     13  proof 1: rule met, every chip right
%     14  proof 2: rule broken, chips fail as predicted
%     15  proof 3: the errors must be added
%   D. The circuit behind the weights
%     16  the switch of every step
%     17  the redundancy left, and what it could buy
%     18  comparator offset
%     19  plate parasitics
%   E. Everything together
%     20  the noise sources, simulated
%     21  calibration and the first honest ENOB
%   Parked (not run here): parked/p1_wait_per_step.m, parked/p2_weights_by_search.m

steps = {'s01_specification_in_charge', 's02_one_ideal_conversion', 's03_memory_cell_ktc_noise', ...
         's04_memory_cell_gain_tones', 's05_memory_cell_extra_charge', 's06_charge_balance', ...
         's07_noise_budget', 's08_binary_cdac_mismatch', 's09_redundancy_tolerance', ...
         's10_errors_per_decision', 's11_decisions_that_fit', 's12_weights', ...
         's12b_weights_for_uncertain_errors', ...
         's13_proof_rule_met', 's14_proof_rule_broken', 's15_proof_errors_add_up', ...
         's16_switch_per_step', 's17_redundancy_left', 's18_comparator_offset', ...
         's19_plate_parasitics', 's20_noise_sources', 's21_calibration_and_enob'};

if nargin < 1
    first = 1;
end
if nargin < 2
    last = 21;
end
% The step number is in the name (s12b is step 12 too).
number = zeros(1, numel(steps));
for i = 1 : numel(steps)
    number(i) = str2double(steps{i}(2:3));
end

diary off;
if exist('local_run.txt', 'file')
    delete('local_run.txt');
end
diary('local_run.txt');
for i = find(number >= first & number <= last)
    fprintf('\n=============== %s ===============\n', steps{i});
    run_one(steps{i});
end
diary off;
fprintf('\nDone. The printout is in local_run.txt\n');
end


function run_one(name)
try
    eval(name);
    close all;
catch problem
    fprintf('STEP STOPPED: %s\n', problem.message);   % the next steps still run
end
end

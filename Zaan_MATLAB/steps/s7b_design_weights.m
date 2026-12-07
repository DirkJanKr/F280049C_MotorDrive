%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   STEP 7b: DESIGN THE WEIGHTS FOR A FIXED NUMBER OF DECISIONS, WITH     %
%                       THE SMALLEST CDAC SWITCHES                        %
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% QUESTION
% Step T fixes the number of decisions (N_dec). Which weight list with N_dec
% decisions needs the smallest CDAC switches?
%
% ANSWER
% Run it: the printout ends with the chosen list. With the real (local)
% values the numbers are in local_run.txt, not here (NDA).
%
% THE STORY
% 1. Settling, in time constants. A connected step charges the node through
%    the switch resistance: the part still missing after a wait of n time
%    constants is  eps = e^(-n)  (n = 1 leaves 37 %, 2.3 leaves 10 %, 4.6 leaves 1 %).
% 2. Binary has no tolerance, so a full-scale step must be within half an LSB:
%    eps 2^B <= 1/2  ->  n = ln(2^(B+1)) = 7.6 for every step.
% 3. Redundancy gives every decision a tolerance (step 6). The unsettled part
%    of the step before is one more error that must fit in it (step 7a), so
%    most steps may go after fewer time constants.
% 4. Why the number of decisions is fixed. One decision is one round of the
%    comparator clock (step T). The CDAC settles inside that round, so a
%    shorter settling does not make the round shorter. Redundancy therefore
%    buys no time. It buys smaller switches and tolerance for errors; step T
%    gives N_dec, and here we only choose how to spend the tolerance.
% 5. Building one list (build_weights.m): backwards from the small steps,
%    each step as large as the decisions after it allow, in whole units.
%    One unit moves lsb_u = 2 C_u V_REF / Q_LSB LSB; the steps below one unit
%    are made by halving one unit (halving_tail.m: 4 LSB per unit -> 2 1 1).
%    The settling n used while building is only a knob: different n give
%    different lists. Each list is then judged by its real waits (point 6).
% 6. The cost of a list. Every step k must settle n_k time constants
%    (step_waits.m, step 7b2) inside the same window. A step of C_k with n_k
%    needs tau_k = window / n_k, so a switch with R_k ~ tau_k / C_k: its width
%    is W_k ~ 1 / R_k ~ C_k n_k. The total switch width (gate load on the
%    drivers, charge injection, driver power) is therefore proportional to
%        load = sum over the steps of units_k x n_k     [unit switches]
%    (a halving step uses the switch of one unit). The best list has N_dec
%    decisions and the smallest load; the longest wait sets the fastest switch.
%
% HAND CHECK (do this on paper)
% Binary at 4 LSB per unit: 256 ... 4 LSB are 64 32 16 8 4 2 1 units, the
% halving steps 2 and 1 LSB use one unit each: 129 units. All wait 7.6 tau:
% load = 129 x 7.6 = 980. A redundant list where most steps wait 2 to 4 tau
% needs about a third of that.
%
% WHAT THE CODE DOES
%   1) values   2) a sweep of the building knob: every list, its decisions,
%   longest wait and load   3) the chosen list, against binary and w_design

clear; close all; clc;
zaan_constants;

%% -----------------------------
% 1) Values
% -----------------------------
Q_LSB = N_ch * C_M * V_FS / 2^N_bits;
V_REF = alpha * V_FS / 2;
lsb_u = 2 * C_u * V_REF / Q_LSB;                 % LSB per unit capacitor
tail  = halving_tail(lsb_u);
fprintf('unit %.1f fF = %.2f LSB, spread %.2f %%; tail %s; offset %.2f mV; decisions wanted: %d\n\n', ...
        C_u*1e15, lsb_u, 100*A_C/sqrt(C_u*1e15), num2str(tail), v_os*1e3, N_dec);
cost = @(w, n) sum(max(w / lsb_u, 1) .* n);       % load [unit switches x tau]

%% -----------------------------
% 2) Sweep of the building knob
% -----------------------------
nt_list = [7.6 6 5 4.6 4.3 4 3.7 3.4 3.2 3 2.8 2.6 2.4];
best = [];  best_load = inf;  seen = {};
fprintf(' knob [tau]  decisions  longest wait  load   list\n');
for nt = nt_list
    w = build_weights(nt, v_os, tail, false, g_margin, d_margin);
    if isempty(w), fprintf('%9.1f   no list\n', nt); continue, end
    key = num2str(w);
    if any(strcmp(seen, key)), continue, end
    seen{end+1} = key;
    n = step_waits(w, v_os, d_margin, last_err, min_wait);
    if any(isnan(n)), fprintf('%9.1f %8d   no room at a decision   %s\n', nt, numel(w)+1, key); continue, end
    L = cost(w, n);
    fprintf('%9.1f %8d %11.1f %8.0f   %s\n', nt, numel(w)+1, max(n), L, key);
    if numel(w) + 1 == N_dec && L < best_load, best = w; best_load = L; best_n = n; end
end

%% -----------------------------
% 3) The chosen list
% -----------------------------
wb = [2.^(N_bits-2 : -1 : log2(lsb_u)), tail(1:end-1)];   % binary: whole units, then halvings
fprintf('\nbinary (%d decisions, all 7.6 tau): load %.0f\n', numel(wb)+1, cost(wb, 7.6*ones(size(wb))));
nd = step_waits(w_design, v_os, d_margin, last_err, min_wait);
if all(~isnan(nd))
    fprintf('w_design now (%s): %d decisions, longest wait %.1f, load %.0f\n', num2str(w_design), numel(w_design)+1, max(nd), cost(w_design, nd));
else
    fprintf('w_design now (%s): no room at a decision with these values\n', num2str(w_design));
end
if isempty(best)
    fprintf('no list with %d decisions: change the knob range or the decisions\n', N_dec);
else
    fprintf('\nCHOSEN for %d decisions: %s\n', N_dec, num2str(best));
    fprintf('waits [tau]: %s\nlongest %.1f tau, load %.0f (%.0f %% of binary)\n', num2str(best_n, '%5.1f'), ...
            max(best_n), best_load, 100*best_load/cost(wb, 7.6*ones(size(wb))));
    fprintf('put it in zaan_local.m as  w_design = [%s];  and run the later steps\n', num2str(best));
end

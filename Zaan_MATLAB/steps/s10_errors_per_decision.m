%% ========================================================================
%  STEP 10 of 21   WHICH ERRORS DOES EVERY DECISION HAVE TO ABSORB?
%  (old name: step 7a)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 09 proved: a decision may be wrong by up to its tolerance. So the
%    next question is: by how much CAN each decision be wrong in our chip?
%    The answer is the "need" of every decision. Step 12 uses it to build
%    the weights; steps 13 to 15 prove the rule on real chips.
%
%  THE STORY
%    Three errors move what the comparator sees by a FIXED amount (for a
%    given chip and input). They must fit inside the tolerance.
%      Mismatch: the steps are not exactly their design value (step 08).
%        With calibration the output reads the real weights, but the input
%        must still be reachable with the real steps. At decision k the
%        step itself and all later steps can be off, so their errors
%        (3 sigma, added in power because they are independent) must fit.
%      Offset: the comparator has an offset voltage v_os. As charge it is
%        v_os C_node, and the node grows at every decision (step 06), so the
%        offset charge differs per decision. The part every decision shares
%        just shifts the whole output by s = v_os C_end / Q_LSB [LSB], the
%        output offset (Rabuske eq. 4.63). Only the difference with the last
%        decision uses tolerance: s (C_end - C_node,k) / C_end at decision k,
%        about half of s at decision 1. We write the offset as s, because
%        that is what papers measure (8 Dec; step 12b).
%      Settling: the step before has not fully arrived when the comparator
%        looks; the missing part e^(-n tau) w(k-1) is an error at decision k.
%    These three can push the same way, so they are ADDED:
%        need_k = mismatch + offset + settling          (step 15 proves why)
%    Noise is different: it only flips a decision when the charge left is
%    within the noise, so it leaves an error of about its own size, repaired
%    or not. It needs no tolerance; the graph shows it only for comparison.
%    THE RULE: if need_k <= t_k at every decision that has tolerance, no code
%    is lost. (Function errors_per_decision.m does the bookkeeping.)
%
%  HOW WE GOT HERE
%    20 Nov  the rule and the graph (the same as on the workbench).
%     3 Dec  you: settling stays at the full 7.6 tau (the simple model).
%     7 Dec  one offset value for all steps: 1 mV (A). Before, one step used
%            0.15 mV (Malki 2014) and another 1 mV.
%     8 Dec  written as output offset s_os = 2 LSB (A), twice Chen's -1 LSB
%            after calibration (Chen 2018 p. 123). Now run on the chosen list.
%
%  THE VALUES THIS STEP USES
%    weights     from chosen_weights.m (step 12b builds and explains them)
%    n_set       7.6 tau for every step                     U (3 and 7 Dec)
%    s_os        output offset after calibration, 2 LSB     A
%    v_n         50 uV, only for the noise bars in the graph A
%                (step 07 found 45 uV; steps 20 and 21 use 45 uV. To align.)
%
%  WHAT YOU SHOULD SEE
%    A table: per decision its tolerance, the three errors, the need and the
%    margin. No line may say "NOT COVERED".
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    The need of every decision; its largest value sets the redundant step
%    in step 12, and step 12b builds the list around it.
%  ========================================================================

clear; close all; clc;
zaan_constants;


%% 1) Values
chosen      = chosen_weights();       % the weight list of step 12b
w           = chosen.weights;         % [LSB]
n_tau       = n_set;                  % time constants every step settles: 7.6
settle_left = exp(-n_tau);            % part of a step still missing: e^(-7.6) = 1/2048
v_n         = 50e-6;                  % comparator noise [V rms], only for the graph   A


%% 2) Tolerance and errors per decision
errors = errors_per_decision(w, settle_left, s_os);
Q_LSB  = N_ch * C_M * V_FS / 2^N_bits;
noise3 = 3 * v_n * errors.node_capacitance / Q_LSB;   % comparator noise, 3 sigma [LSB]
n_decisions = numel(errors.tolerance);


%% 3) The table
fprintf('weights: %s;  settling %.1f tau = %.1f %% left\n\n', num2str(w), n_tau, settle_left*100);
fprintf(' dec  tolerance  mismatch  offset  settling   needs   margin   noise 3s\n');
for k = 1 : n_decisions
    t    = errors.tolerance(k);
    need = errors.need(k);
    flag = '';
    if t > 0 && need > t
        flag = '  <- NOT COVERED';
    end
    fprintf('%4d %10.2f %9.2f %7.2f %9.2f %7.2f %8.2f %9.2f%s\n', k, t, errors.mismatch(k), ...
            errors.offset(k), errors.settling(k), need, t - need, noise3(k), flag);
end


%% 4) The graph (as on the workbench)
d    = 1 : n_decisions;
xmax = 3;
figure; hold on; grid on;
barh(d, [errors.mismatch; errors.offset; errors.settling]', 0.6, 'stacked');   % the fixed errors, stacked
barh(d + 0.38, noise3, 0.15, 'FaceColor', [0.7 0.7 0.7]);                      % noise, thin, apart
for k = d
    if errors.tolerance(k) <= xmax
        plot([errors.tolerance(k) errors.tolerance(k)], [k-0.4 k+0.4], 'g-', 'LineWidth', 3);
    else
        text(xmax*0.98, k, sprintf('%.0f ->', errors.tolerance(k)), 'HorizontalAlignment', 'right');
    end
end
set(gca, 'YDir', 'reverse');  xlim([0 xmax]);
xlabel('LSB'); ylabel('decision');
legend('mismatch', 'offset', 'settling', 'noise (needs no tolerance)', 'Location', 'southeast');
title('Fixed errors per decision against the tolerance (green)');

function errors = errors_per_decision(weights, settle_left, offset_voltage)
% ERRORS_PER_DECISION   The tolerance of every decision, and the fixed errors
%                       it must absorb (the rule of step 10)
%
% THE IDEA (step 10 tells the full story)
%   Every decision k has a tolerance t_k (step 09). Three FIXED errors move
%   what the comparator sees, and together they must fit inside t_k:
%     mismatch  the steps are not exactly their design size. At decision k,
%               step k and all later steps can be off: 3 sigma of their
%               errors, added in power (they are independent of each other).
%     offset    the comparator offset v_os is a charge v_os * C_node, and the
%               node grows with every step. The part every decision shares is
%               just a shift of the output; only the difference with the last
%               decision, v_os (C_end - C_node,k), uses tolerance.
%     settling  the step before has not fully arrived yet: the part
%               settle_left * w(k-1) is still missing.
%   need_k = mismatch + offset + settling      (added: step 15 proves why)
%
% INPUTS
%   weights          step sizes in LSB, largest first (n steps, n + 1 decisions)
%   settle_left      part of a step still missing at the next decision,
%                    e^(-number of tau); one number for every step, or one per step
%   offset_voltage   comparator offset left after its calibration [V]
%
% OUTPUT: a struct ("errors") with one row per field, one value per decision:
%   errors.tolerance          t_k [LSB]
%   errors.mismatch           3 sigma of this step and all later ones [LSB]
%   errors.offset             offset error [LSB]
%   errors.settling           unsettled part of the step before [LSB]
%   errors.need               mismatch + offset + settling [LSB]
%   errors.node_capacitance   the node capacitance at every decision [F]

% MATLAB detail: MATLAB has a built-in function called alpha. Writing
% alpha = [] first tells MATLAB that alpha is a plain number in this
% function, so zaan_constants below may fill it in.
alpha = [];
zaan_constants;          % the given values: N_ch, C_M, C_u, A_C, ...

n_steps = numel(weights);

% One LSB of charge, the reference voltage, and how many LSB one unit moves
% (steps 01 and 06).
Q_LSB        = N_ch * C_M * V_FS / 2^N_bits;
V_REF        = alpha * V_FS / 2;
lsb_per_unit = 2 * C_u * V_REF / Q_LSB;
sigma_unit   = A_C / sqrt(C_u * 1e15);      % relative spread of one unit capacitor

% ---- The spread of every step, in LSB --------------------------------
sigma_step = zeros(1, n_steps);
for k = 1 : n_steps
    units = weights(k) / lsb_per_unit;
    if units >= 1
        % A step built from whole units: the unit errors add in power, so
        % the relative spread shrinks with the square root of the units.
        sigma_step(k) = sigma_unit / sqrt(units) * weights(k);
    else
        % A step made by halving one unit: it carries the spread of one unit (A).
        sigma_step(k) = sigma_unit * weights(k);
    end
end

% ---- The node capacitance at every decision ---------------------------
% Decision 1 sees only the memory cells, N_ch C_M. Every step that joins
% adds 2 C_step to each node (Rabuske eq. 4.21). A halving step still uses
% one whole unit capacitor.
node_capacitance    = zeros(1, n_steps + 1);
node_capacitance(1) = N_ch * C_M;
added = 0;
for k = 1 : n_steps
    units = weights(k) / lsb_per_unit;
    added = added + 2 * max(units, 1) * C_u;
    node_capacitance(k+1) = N_ch * C_M + added;
end
C_end = node_capacitance(end);

% ---- Tolerance and the three fixed errors, decision by decision -------
tolerance = tolerance_per_decision(weights);
mismatch  = zeros(1, n_steps + 1);
offset    = zeros(1, n_steps + 1);
settling  = zeros(1, n_steps + 1);

for k = 1 : n_steps + 1
    % Mismatch: this step and all later steps, 3 sigma, added in power.
    % (The last decision has no step of its own: its mismatch is 0.)
    if k <= n_steps
        mismatch(k) = 3 * sqrt(sum(sigma_step(k:end).^2));
    end

    % Offset: only the part that differs from the last decision.
    offset(k) = offset_voltage * (C_end - node_capacitance(k)) / Q_LSB;

    % Settling: the part of the step before that has not arrived yet.
    if k >= 2
        if numel(settle_left) == 1
            part = settle_left;            % the same for every step
        else
            part = settle_left(k-1);       % one value per step
        end
        settling(k) = part * weights(k-1);
    end
end

% ---- Put everything in one struct --------------------------------------
errors.tolerance        = tolerance;
errors.mismatch         = mismatch;
errors.offset           = offset;
errors.settling         = settling;
errors.need             = mismatch + offset + settling;
errors.node_capacitance = node_capacitance;
end

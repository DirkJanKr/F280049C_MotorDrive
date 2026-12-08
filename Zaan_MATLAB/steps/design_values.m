function values = design_values()
% DESIGN_VALUES   The constants that the error bookkeeping needs, in one struct
%
% WHY THIS EXISTS
%   The search of step 12b (chosen_weights.m) calls errors_per_decision.m
%   thousands of times. Reading zaan_constants.m (and zaan_local.m) every
%   time would make it slow, so the values are read once here and handed on.
%   A normal step does not need this: errors_per_decision reads them itself.

alpha = [];              % MATLAB detail: see the note in errors_per_decision.m
zaan_constants;

values.C_TH         = N_ch * C_M;                    % memory capacitance on each node [F]
values.Q_LSB        = N_ch * C_M * V_FS / 2^N_bits;  % one LSB as charge [C]
values.V_REF        = alpha * V_FS / 2;              % [V]
values.C_u          = C_u;                           % unit capacitor [F]
values.lsb_per_unit = 2 * C_u * values.V_REF / values.Q_LSB;
values.sigma_unit   = A_C / sqrt(C_u * 1e15);        % relative spread of one unit
values.full_scale   = 2^(N_bits - 1);                % 512 LSB
values.d_margin     = d_margin;
values.last_err     = last_err;
values.n_set        = n_set;
values.N_dec        = N_dec;
end

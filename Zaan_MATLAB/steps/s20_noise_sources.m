%% ========================================================================
%  STEP 20 of 21   THE NOISE SOURCES OF STEP 07, NOW SIMULATED
%  (old name: step 7h)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 07 listed CDAC kT/C, comparator noise and clock jitter as
%    formulas only, because the CDAC did not exist yet. Now it does (step
%    12). Before step 21 adds them all together, we check each formula
%    against a simulated conversion, one source at a time.
%
%  THE QUESTION
%    Does the simulated conversion give the same rms charge as the formula,
%    for every source?
%
%  THE STORY (where each source enters)
%    a) CDAC kT/C. Every step capacitor C_k is precharged to V_REF through a
%       switch; when the switch opens, kT/C noise is frozen on it: charge
%       sqrt(kB T C_k). Connected across the nodes it moves Q = Q+ - Q- by
%       twice that. The output adds the nominal weight, so this error stays:
%           q = sqrt(sum 4 kB T C_k) = sqrt(4 kB T C_DAC)
%       (Rabuske eq. 4.100, x2 for Q+ - Q-)
%    b) Comparator noise v_n. It disturbs the decision, not the charge. A
%       wrong early decision is repaired by the later steps (redundancy), so
%       only the last decision counts, where the node is C_end:
%           q = v_n C_end
%    c) Clock jitter on the write. A time error sigma_t on a slope dV/dt is a
%       voltage error; on the memory capacitance it is a charge error. For a
%       full-scale sine at f_max (all channels with the same clock: worst case)
%           q = C_TH 2 pi f_max sigma_t (V_FS / 2) / sqrt(2)
%    Switch noise during the conversion has no closed formula in Rabuske;
%    it stays a placeholder until a Cadence transient-noise run.
%
%  HOW WE GOT HERE
%    22 Nov  this step (old 7h): every source within a few % of its formula.
%     7 Dec  now run on the standard list of step 12.
%     8 Dec  now run on the chosen list of step 12b.
%
%  HAND CHECK (public stand-ins)
%    a) C_DAC about 2.24 pF: sqrt(4 x 1.38e-23 x 300 x 2.24e-12) = 0.192 fC = 0.044 LSB
%    b) 45 uV x 8.96 pF = 0.40 fC = 0.092 LSB
%    c) 4.48 pF x 2 pi x 13e6 x 1e-12 x 0.5 / sqrt(2) = 0.129 fC = 0.030 LSB
%
%  THE VALUES THIS STEP USES
%    v_n 45 uV (step 07 allowance, A); jitter 1 ps rms (A); T 300 K (A);
%    2e5 random inputs, seed 3.
%
%  HOW THE CODE MEASURES ONE SOURCE
%    Convert many random inputs with ideal capacitors: the error is only the
%    rounding (quantisation). Convert again with one source switched on. The
%    extra error power is that source:  q = sqrt(P_with - P_without).
%
%  WHAT YOU SHOULD SEE
%    A table: simulated against formula for each source, and "CHECK OK".
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    Confidence in the noise numbers that step 21 adds up.
%  ========================================================================

clear; close all; clc;
zaan_constants;
C_TH   = N_ch * C_M;
Q_LSB  = C_TH * V_FS / 2^N_bits;
V_REF  = alpha * V_FS / 2;
chosen = chosen_weights();
w      = chosen.weights;
Q      = w * Q_LSB;                                % ideal step charges [C]
C_k    = Q / (2 * V_REF);                          % step capacitors [F]
C_node = C_TH + [0, cumsum(2 * C_k)];              % node at every decision [F]
C_end  = C_node(end);

rng(3, 'twister');                                 % the same random numbers every run
N = 2e5;
x = (rand(1, N) - 0.5) * 1000 * Q_LSB;             % random inputs over the range [C]


%% 0) Without any source: only the rounding error
setup = ideal_setup(Q);
y = one_conversion(x, setup);
power_without = mean((y - x).^2);                  % [C^2]


%% a) CDAC kT/C
setup = ideal_setup(Q);
setup.precharge_noise = 2 * sqrt(kB * T * C_k);    % each step's charge noise [C]
y = one_conversion(x, setup);
q_a = sqrt(max(mean((y - x).^2) - power_without, 0));
f_a = sqrt(4 * kB * T * sum(C_k));


%% b) Comparator noise, 45 uV rms (the step 07 allowance)
v_n   = 45e-6;
setup = ideal_setup(Q);
setup.noise_charge = v_n * C_node;                 % the noise voltage as charge on the node
y = one_conversion(x, setup);
q_b = sqrt(max(mean((y - x).^2) - power_without, 0));
f_b = v_n * C_end;


%% c) Clock jitter on the write, sine at f_max
sigma_t = 1e-12;                                   % rms jitter [s]                  A
t_samples = (0 : N-1) / fs;
amplitude = C_TH * V_FS / 2 * 0.98;                % full-scale sine amplitude [C]
x_right = amplitude * sin(2*pi*f_max*t_samples);
x_late  = amplitude * sin(2*pi*f_max*(t_samples + sigma_t*randn(1, N)));   % sampled at the wrong moment
% The jitter error enters BEFORE the conversion, as a wrong input charge.
% Measured there: it is 0.001 LSB^2 next to 0.083 LSB^2 of quantisation, too
% small to pull out of the converted output with 2e5 samples (+-25 % scatter).
q_c = sqrt(mean((x_late - x_right).^2));
f_c = C_TH * 2*pi*f_max * sigma_t * V_FS/2 / sqrt(2);


%% Results
names     = {'a) CDAC kT/C', 'b) comparator 45 uV', 'c) jitter 1 ps, f_max'};
simulated = [q_a q_b q_c];
formula   = [f_a f_b f_c];
fprintf('source                  simulated [fC]  formula [fC]   [LSB]   [LSB^2]\n');
for i = 1 : 3
    fprintf('%-22s %10.3f %13.3f %9.3f %9.4f\n', names{i}, simulated(i)*1e15, formula(i)*1e15, ...
            simulated(i)/Q_LSB, (simulated(i)/Q_LSB)^2);
end
if all(abs(simulated ./ formula - 1) < 0.1)
    disp('CHECK OK: every source follows its formula')
else
    disp('CHECK FAILED')
end

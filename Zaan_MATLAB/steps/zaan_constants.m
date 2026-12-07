%% zaan_constants.m   All given values of the Zaan converter, in one place
% This is a script, not a function: every step runs it at the top with
%     zaan_constants;
% and then has all these variables in its workspace.
% Status after each value:  S = paper or PDK   D = derived   A = assumption   U = my or team decision
% Change a value here and every step that runs afterwards uses the new value.

%% -----------------------------
% Physics
% -----------------------------
kB = 1.380649e-23;   % Boltzmann constant [J/K]                                   S
T  = 300;            % temperature [K]                                            A

%% -----------------------------
% Specification
% -----------------------------
N_bits   = 10;       % output bits                                                U
fs       = 40e6;     % sample rate [S/s]                                          U
V_FS     = 1.0;      % full scale, differential peak-to-peak [V]                  U
N_ch     = 16;       % channels summed into one converter (one tile)              U
ENOB_aim = 9.5;      % effective number of bits we aim for                        U
f_max    = 13e6;     % highest signal frequency, band edge [Hz]                   U

%% -----------------------------
% Beamformer and memory cells
% -----------------------------
C_M     = 280e-15;   % one memory capacitor [F]                                   A (start value)
M_cells = 22;        % memory cells per channel                                   D (±15 deg, 25 ns slots)
pitch   = 200e-6;    % element pitch [m]                                          U
c_sound = 1540;      % speed of sound in tissue [m/s]                             S
theta   = 15;        % steering angle used in the studies [deg]                   U

%% -----------------------------
% Capacitor matching: CDAC in MOM, memory cells in MIM (27 Nov)
% -----------------------------
A_C     = 0.0103;    % CDAC, MOM: sigma(C)/C of one capacitor = A_C / sqrt(C in fF)  A (public stand-in; the foundry value is in zaan_local.m)
A_C_mem = 0.0499;    % memory cells, MIM: same definition                          S (PDK Fig. 16)
C_u = 35e-15;        % CDAC unit capacitor [F]                                     A (public stand-in; the MOM cell is in zaan_local.m)

%% -----------------------------
% Charge balance
% -----------------------------
alpha = 1;           % alpha = N C_M / (2 C_DAC), fixed at 1 for now              U (review 18 Nov)

%% -----------------------------
% The weight list in use (steps 7 onward)
% -----------------------------
w_design = [200 160 80 40 16 16 8 4 2 1 1];   % step weights [LSB]: step 7b at 3.7 tau, 2 % gain and 0.2 LSB margin   U (23 Nov)

%% -----------------------------
% Design rules shared by steps 7 and 8 (one value for every step)
% -----------------------------
v_os     = 1e-3;     % comparator offset left after its calibration [V]           A (7 Dec: one value for all steps; was 0.15 mV in 7b, 1 mV in 8)
d_margin = 0.2;      % margin every decision with tolerance keeps free [LSB]      A (step 7b)
g_margin = 0.02;     % gain margin: the steps reach 2 % beyond full scale         A (step 7b)
last_err = 0.1;      % settling error allowed at the decisions without tolerance [LSB]   A (steps 9b, 7b2)
min_wait = 1;        % shortest wait of any step [tau] (switch drivers, logic)    A (step 7b2, parked)
n_set    = log(2^(N_bits+1));   % one wait for every step [tau] = 7.6: a full-scale step within 1/2 LSB   U (3 and 7 Dec: simple model)

%% -----------------------------
% Timing at the slow corner (step T). Public stand-ins here; own Cadence values in zaan_local.m
% -----------------------------
t1_cmp   = 431e-12;  % comparator decision, Li 2024 post-layout, tt, 1/10 sigma input [s]   S (Li Table 3.2, p. 31)
t3_cmp   = 137e-12;  % comparator reset, Li 2024 post-layout, tt [s]              S (Li Table 3.3, p. 32)
t1_sch   = 367e-12;  % the same on schematic [s]                                  S (Li p. 31)
t3_sch   = 80.5e-12; % [s]                                                        S (Li p. 32)
k_slow   = 1.4;      % ss / tt, applied to the comparator as well                 A
t2_ss    = 1.4 * 736e-12;  % decision -> CMP CLK falls [s]   stand-in: Wang 2026 post-layout x k_slow   S x A (Wang Table 3.3, p. 31)
t4_ss    = 1.4 * 783e-12;  % reset done -> CMP CLK rises [s] stand-in, as t2      S x A
t5_ss    = 1.4 * 511e-12;  % decision -> CDAC switch gate [s] stand-in: Wang t logic   S x A (Wang Table 3.4, p. 32)
t_read   = 0.5e-9;   % read slot at ss: non-overlap + read-switch driver + node settling [s]   A (7 Dec)
t_short  = 0.39e-9;  % node short at ss [s]                                       A
t_spare  = 1e-9;     % spare at ss for slow (metastable) decisions [s]            A (owner, 3 Dec)
offset_every_conversion = true;   % offset comparison in every conversion (Chen p. 118)   U (23 Nov)
N_dec    = 12;       % decisions per conversion: step T with the own Cadence delays   D, U (7 Dec)

%% -----------------------------
% Local values under NDA (foundry, PDK, own Cadence)
% -----------------------------
% zaan_local.m is git-ignored and never committed. When it exists it overrides
% the stand-in values above (A_C, C_u, C_M, ...) with the real ones.
if exist('zaan_local', 'file'), zaan_local; end

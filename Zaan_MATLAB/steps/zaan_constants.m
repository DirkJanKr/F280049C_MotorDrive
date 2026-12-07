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
A_C     = 0.0103;    % CDAC, MOM: sigma(C)/C of one capacitor = A_C / sqrt(C in fF)  U (27 Nov, stand-in, not the PDK value)
A_C_mem = 0.0499;    % memory cells, MIM: same definition                          S (PDK Fig. 16)
C_u = 35e-15;        % CDAC unit capacitor: the smallest MIM in the PDK [F]       S (PDK)

%% -----------------------------
% Charge balance
% -----------------------------
alpha = 1;           % alpha = N C_M / (2 C_DAC), fixed at 1 for now              U (review 18 Nov)

%% -----------------------------
% The weight list in use (steps 7 onward)
% -----------------------------
w_design = [200 160 80 40 16 16 8 4 2 1 1];   % step weights [LSB]: step 7b at 3.7 tau, 2 % gain and 0.2 LSB margin   U (23 Nov)

%% -----------------------------
% Local values under NDA (foundry, PDK, own Cadence)
% -----------------------------
% zaan_local.m is git-ignored and never committed. When it exists it overrides
% the stand-in values above (A_C, C_u, C_M, ...) with the real ones.
if exist('zaan_local', 'file'), zaan_local; end

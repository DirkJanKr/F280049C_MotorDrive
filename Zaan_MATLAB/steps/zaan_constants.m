%% ========================================================================
%  ZAAN_CONSTANTS   Every given value of the Zaan converter, in one place
%  ========================================================================
%  Every step starts with the line
%      zaan_constants;
%  That runs this file. After it, every value below exists inside the step.
%  Change a value here, and every step you run afterwards uses the new value.
%
%  Every value carries a status, so you always know how sure it is:
%     S   from a paper, a datasheet or the PDK (with the page)
%     D   derived: worked out from other values
%     A   assumption: a reasonable guess that still has to be checked
%     U   a decision by you (or the team), with the date
%
%  Since 9 Dec the foundry coefficients, the MOM cells and your own Cadence
%  delays are in this file: you confirmed they are not under NDA. zaan_local.m
%  (git ignored) still runs at the end when it exists, and every value set
%  there REPLACES the value of the same name here. Use it only for local
%  experiments.
%
%  Note for the workbench: a test (SAR_ADC_Simulator/test/matlab-sync.test.mjs)
%  reads C_M, alpha, N_ch, N_bits, V_FS, fs, M_cells, ENOB_aim, C_u, A_C and
%  w_design from this file. Keep those lines as "name = number;" at the start
%  of a line, or the test cannot read them.


%% ------------------------------------------------------------------------
%  1) Physics
%  ------------------------------------------------------------------------
kB = 1.380649e-23;   % Boltzmann constant [J/K]                                   S
T  = 300;            % temperature for the noise [K] (27 C)                       A
% Open point: the timing is checked at 85 C (358 K). At 358 K every kT/C
% noise power is 19 % larger than at 300 K. For later.


%% ------------------------------------------------------------------------
%  2) The specification: what the converter must do
%  ------------------------------------------------------------------------
% These came with the thesis assignment and the system (beamformer, probe).
N_bits   = 10;       % output bits                                                U
fs       = 40e6;     % sample rate [samples per second]                           U
V_FS     = 1.0;      % full scale: differential, peak to peak [V]                 U
N_ch     = 16;       % channels added into one converter (one tile)               U
f_max    = 13e6;     % highest signal frequency: edge of the echo band [Hz]       U
ENOB_aim = 9.5;      % effective number of bits we first aimed for                U
% ENOB_aim is OUTDATED: on 18 Nov an ENOB below 9.5 was accepted and a new
% target is not set yet. It stays here because step 01 and step 07 show how a
% target turns into a noise budget, and because the workbench reads it.


%% ------------------------------------------------------------------------
%  3) The beamformer and its memory cells
%  ------------------------------------------------------------------------
% Every channel writes its sample into a memory cell; the cells of 16
% channels are later read together onto the converter's input nodes.
C_M     = 270.4e-15; % one memory capacitor [F]: working value, NOT set           D (7 Dec)
% C M is not decided (you, 9 Dec): it follows from the new CDAC, alpha and the
% LSB per unit. 270.4 fF = 64 alpha C_u / 4 makes one fm4m1 unit move exactly
% 4 LSB (step 06). 280 fF was the start value of the review of 18 Nov.
% Step 03 shows kT/C allows much smaller; since 8 Dec the CDAC, not the
% mismatch tones (step 04), sets the cell.
M_cells = 22;        % memory cells per channel                                   D
% 22 cells: steering to 15 degrees across 16 elements needs up to
% 15 x 200 um x sin(15 deg) / 1540 m/s = 504 ns of delay = 20.2 samples of 25 ns.
% Why 22 and not 21 is not written down anywhere (open question).
pitch   = 200e-6;    % element pitch of the probe [m]                             U
c_sound = 1540;      % speed of sound in tissue [m/s]                             S
theta   = 15;        % steering angle used in the studies [degrees]               U


%% ------------------------------------------------------------------------
%  4) Capacitor matching
%  ------------------------------------------------------------------------
% sigma(C)/C of ONE capacitor = A_C / sqrt(C in fF): a bigger capacitor
% matches better, with the square root of its size.
% History:
%   25 Nov  PDK Monte Carlo: MOM matched about 30 times better than MIM.
%   27 Nov  CDAC in MOM, memory cells in MIM (decided). A_C = 0.0103 put in
%           as a public stand-in for MOM.
%    1 Dec  the analog team: in silicon MOM is only about 2 times better.
%    2 Dec  the foundry: the MOM model is predictive, "very ideal"; design
%           with their baseline or worst-case coefficient.
%    7 Dec  design with the WORST case (foundry advice), worked out from the
%           measured area of the fm4m1 cell.
%    9 Dec  values moved here from zaan_local.m (not NDA, you).
% Foundry mismatch parameters (Spectre, pair, per sqrt(area); mail of 2 Dec):
amfc_model = 0.4212e-8;   % MOM, predictive model: "very ideal", do not design with it  S
amfc_worst = 0.15e-6;     % MOM, advised worst case [m]                                S
amfc_base  = 0.05e-6;     % MOM, advised baseline (same as MIM) [m]                    S
amimcap2   = 0.05e-6;     % MIM, silicon based [m]                                     S
% MOM unit cells, minimum size, 6 fingers (PDK):
C_fm2m1 = 71.8e-15;  C_fm3m1 = 12.3e-15;  C_fm4m1 = 16.9e-15;  C_fm5m1 = 21.5e-15;   % [F]  S
% fm4m1 measured in layout (7 Dec, ruler): finger area 3.08 x 6.04 um = 18.60 um2
% (outer box with guard ring 5.42 x 8.38 um).
%   pair sigma = 0.15 um / sqrt(18.60 um2) = 3.48 %, one capacitor 2.46 %
%   as A / sqrt(C in fF): 0.02459 x sqrt(16.9) = 0.1011 (worst), 0.0337 (baseline)
A_C_fm4m1_worst = 0.1011; % [1/sqrt(fF)]                                             D (S area)
A_C_fm4m1_base  = 0.0337; % [1/sqrt(fF)]                                             D (S area)
A_C     = 0.1011;    % CDAC (MOM), design with the worst case [1/sqrt(fF)]        D, U (7 Dec)
A_C_mem = 0.0499;    % memory cells (MIM) [1/sqrt(fF)]                            S (PDK Fig. 16; foundry 0.05)
C_u = 16.9e-15;      % CDAC unit capacitor: fm4m1 [F]                             S, A (start point A, 7 Dec)
% Start point B instead: C_u = C_fm3m1, alpha = 1.5, C_M = 295.2e-15.


%% ------------------------------------------------------------------------
%  5) The charge balance
%  ------------------------------------------------------------------------
% alpha = N_ch C_M / (2 C_DAC): how big the memory charge is next to the
% CDAC (Rabuske eq. 4.58). Decided in the review of 18 Nov: alpha = 1, so
% V_REF = alpha V_FS / 2 = 0.5 V, delivered from outside the chip (step 06).
alpha = 1;           % charge balance                                             U (18 Nov)


%% ------------------------------------------------------------------------
%  6) The weight list for the workbench
%  ------------------------------------------------------------------------
% The steps do NOT use this list any more. Since 7 Dec the weights follow a
% fixed rule (step 12, function standard_weights.m): binary steps plus two
% redundant steps. Every step that needs the weights calls standard_weights,
% so the list always fits the values in this file and in zaan_local.m.
% This line is the old list of 23 Nov (built by a search at 3.7 tau, see
% parked/p2_weights_by_search.m). It stays only because the workbench still
% starts from it (test above). To change: workbench and this line together.
% 9 Dec: set to the chosen list of step 12b (chosen_weights.m, 12 decisions,
% every step 7.6 tau), so the workbench starts from the same list. Old list of
% 23 Nov: 200 160 80 40 16 16 8 4 2 1 1 (3.7 tau).
w_design = [208 156 80 40 20 8 8 4 2 1 1];   % workbench start list = step 12b      D, U (8 Dec), MATLAB estimate


%% ------------------------------------------------------------------------
%  7) Design rules: one value for every step (7 Dec)
%  ------------------------------------------------------------------------
% Before 7 Dec some steps had their own value (offset 0.15 mV in one step,
% 1 mV in another). Now every step uses the values below.
s_os     = 2;        % output offset left after calibration [LSB]                A (8 Dec)
s_os_raw = 6;        % output offset without calibration [LSB]                   S (Chen 2018 p. 123)
% The offset is written as OUTPUT offset s in LSB (8 Dec): that is what papers
% measure. Chen 2018 (p. 123, one subarray, his comparator): about 6 LSB
% before his background calibration, -1 LSB after. s_os = 2 LSB is twice his
% calibrated value (A). In the model: the comparator offset voltage is
% v_os = s Q_LSB / C_end (C_end: the node at the last decision).
v_os     = 1e-3;     % the old way, as a voltage [V]: only the parked files use it  A
d_margin = 0.2;      % margin every decision with tolerance keeps free [LSB]     A (23 Nov)
g_margin = 0.02;     % gain margin: the steps reach 2 % beyond full scale        A (23 Nov)
last_err = 0.1;      % settling error allowed at decisions without tolerance [LSB]  A
min_wait = 1;        % shortest wait of any step [tau] (parked file p1 only)     A
n_set    = log(2^(N_bits+1));   % how long every step settles [tau] = 7.6       U (3 and 7 Dec)
% n_set = ln(2^11) = 7.6 tau: after 7.6 time constants a full-scale step has
% settled to half an LSB. This is the standard simple model: every step gets
% the same wait. You decided (3 Dec, again 7 Dec): start simple, add a
% different wait per step only after a decision.


%% ------------------------------------------------------------------------
%  8) Timing at the slow corner (step 11)
%  ------------------------------------------------------------------------
% One decision is one round of the comparator clock CMP CLK:
%   t1  CMP CLK rises -> the comparator decides
%   t2  decision -> CMP CLK falls          (clock gates: the orange path)
%   t3  the comparator resets
%   t4  reset done -> CMP CLK rises again  (clock gates)
%   t5  decision -> the CDAC switch gate   (logic: the blue path)
% Comparator: Li 2024 (a TU Delft thesis with the same comparator as Chen
% 2018), times k_slow. Clock gates and logic: your own Cadence runs (3 Dec,
% standard cells; the blue path with bus X4, gate, DFF, driver INV X2 + X8,
% 50 fF load A). Moved here from zaan_local.m on 9 Dec.
t1_cmp   = 431e-12;  % comparator decision, Li post-layout, tt, input 1/10 sigma [s]  S (Li Table 3.2, p. 31)
t3_cmp   = 137e-12;  % comparator reset, Li post-layout, tt [s]                    S (Li Table 3.3, p. 32)
t1_sch   = 367e-12;  % the same on schematic [s]                                   S (Li p. 31)
t3_sch   = 80.5e-12; % [s]                                                         S (Li p. 32)
k_slow   = 1.44;     % ss / tt of the standard cells, used for the comparator too  D, A
t2_tt    = 322.1e-12;  t4_tt = 330.9e-12;                % [s]  S (own Cadence, tt)
t5_tt    = (117.6 + 86.52 + 200.2 + 115.9) * 1e-12;      % [s]  S (own Cadence, tt, sum of pieces)
t2_ss    = 455.2e-12;  % decision -> CMP CLK falls [s]                              S (own Cadence, ss 85 C)
t4_ss    = 481.4e-12;  % reset done -> CMP CLK rises [s]                            S (own Cadence, ss 85 C)
t5_ss    = (163.7 + 132.1 + 289.6 + 162.0) * 1e-12;  % decision -> CDAC switch gate [s]  S (own Cadence, ss 85 C)
% Earlier stand-ins: Wang 2026 post-layout x 1.4 (736, 783, 511 ps; Tables 3.3, 3.4).
t_read   = 0.5e-9;   % read slot at ss: non-overlap, read-switch driver, settling [s]  A (7 Dec)
t_short  = 0.39e-9;  % node short at ss [s]                                         A
t_spare  = 1e-9;     % spare at ss for slow (metastable) decisions [s]              A (you, 3 Dec)
offset_every_conversion = true;   % one offset comparison in every conversion (Chen p. 118)   U (23 Nov)
N_dec    = 12;       % decisions per conversion: what step 11 finds with your Cadence delays  D, U (7 Dec)


%% ------------------------------------------------------------------------
%  9) Local experiments
%  ------------------------------------------------------------------------
% zaan_local.m is git-ignored. When it exists, it runs now and replaces any
% value above with the same name. Keep it empty unless you try something.
if exist('zaan_local', 'file')
    zaan_local;
end

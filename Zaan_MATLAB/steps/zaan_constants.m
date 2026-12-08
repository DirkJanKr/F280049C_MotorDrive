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
%  Values under NDA (foundry coefficients, PDK cells, your own Cadence
%  delays) are NOT in this file. They live in zaan_local.m, which git ignores
%  and which is never committed. The last lines of this file run zaan_local.m
%  when it exists, and every value set there REPLACES the value of the same
%  name here. Without zaan_local.m all steps still run, with the public
%  stand-in values below (marked "stand-in").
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
C_M     = 280e-15;   % one memory capacitor [F]                                   A (start value)
% 280 fF is the start value of the review of 18 Nov. Locally (zaan_local.m,
% 7 Dec) it becomes 270.4 fF, so that one CDAC unit moves exactly 4 LSB
% (step 06 shows why). Step 03 shows kT/C allows much smaller; step 04 shows
% the tones from mismatch are what keeps the cell this large.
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
%           with their baseline or worst-case coefficient (values NDA).
%    7 Dec  design with the WORST case (foundry advice). The real value,
%           worked out from the area of your MOM unit cell, is in zaan_local.m.
A_C     = 0.0103;    % CDAC (MOM) [1/sqrt(fF)]                                    A (stand-in; real value in zaan_local.m)
A_C_mem = 0.0499;    % memory cells (MIM) [1/sqrt(fF)]                            S (PDK Fig. 16)
C_u = 35e-15;        % CDAC unit capacitor [F]                                    A (stand-in; real MOM cell in zaan_local.m)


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
w_design = [200 160 80 40 16 16 8 4 2 1 1];   % old list of 23 Nov, workbench only   U (23 Nov), replaced 7 Dec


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
% Public stand-ins here (Li 2024 and Wang 2026, two TU Delft theses with the
% same comparator as Chen 2018). Your own Cadence delays are in zaan_local.m.
t1_cmp   = 431e-12;  % comparator decision, Li post-layout, tt, input 1/10 sigma [s]  S (Li Table 3.2, p. 31)
t3_cmp   = 137e-12;  % comparator reset, Li post-layout, tt [s]                    S (Li Table 3.3, p. 32)
t1_sch   = 367e-12;  % the same on schematic [s]                                   S (Li p. 31)
t3_sch   = 80.5e-12; % [s]                                                         S (Li p. 32)
k_slow   = 1.4;      % slow corner / typical: how much slower ss is than tt        A
t2_ss    = 1.4 * 736e-12;  % decision -> CMP CLK falls [s]: Wang post-layout x 1.4   S x A (Wang Table 3.3, p. 31)
t4_ss    = 1.4 * 783e-12;  % reset done -> CMP CLK rises [s], as t2                  S x A
t5_ss    = 1.4 * 511e-12;  % decision -> CDAC switch gate [s]: Wang logic x 1.4      S x A (Wang Table 3.4, p. 32)
t_read   = 0.5e-9;   % read slot at ss: non-overlap, read-switch driver, settling [s]  A (7 Dec)
t_short  = 0.39e-9;  % node short at ss [s]                                         A
t_spare  = 1e-9;     % spare at ss for slow (metastable) decisions [s]              A (you, 3 Dec)
offset_every_conversion = true;   % one offset comparison in every conversion (Chen p. 118)   U (23 Nov)
N_dec    = 12;       % decisions per conversion: what step 11 finds with your Cadence delays  D, U (7 Dec)


%% ------------------------------------------------------------------------
%  9) Your local values under NDA
%  ------------------------------------------------------------------------
% zaan_local.m is git-ignored and never committed. When it exists, it runs
% now and replaces the stand-ins above (A_C, C_u, C_M, the delays, ...).
if exist('zaan_local', 'file')
    zaan_local;
end

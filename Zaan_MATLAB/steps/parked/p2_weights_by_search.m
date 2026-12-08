%% ========================================================================
%  PARKED 2   THE WEIGHTS BY SEARCH (23 Nov)
%  (old: build_weights.m, called by the old step 7b)
%  ========================================================================
%
%  WHY THIS IS PARKED
%    On 23 Nov the weights were not built by a rule but by a search: start
%    at the bottom (the halving tail) and add steps upwards, each one as
%    large as the decisions below it allow, at a short wait of 3.7 tau, with
%    a 2 % gain margin on the reach and 0.2 LSB margin per decision. Then
%    shrink the top steps while everything still fits. With the public
%    stand-ins that gave
%        200 160 80 40 16 16 8 4 2 1 1
%    which became w_design (still the workbench default).
%    7 Dec, you: no optimised lists; use the standard list (step 12).
%    This file only shows where the old list came from.
%
%  HOW TO RUN
%    From the steps folder:  cd parked; p2_weights_by_search
%    It uses build_weights.m and fixed_errors.m in this folder.
%
%  WHAT YOU SHOULD SEE
%    Every try of the search (verbose), then the list. It is NOT the old
%    list any more. On 23 Nov the CDAC was still MIM (its larger mismatch
%    coefficient) and the offset was 0.15 mV. Since then the CDAC is MOM (27
%    Nov) and the offset 1 mV (7 Dec). With today's public stand-ins the
%    same search gives 176 168 80 48 24 16 8 4 2 1 1 (checked 8 Dec).
%    So the old list (still the workbench default) rests on old assumptions.
%  ========================================================================

clear; close all; clc;
addpath('..');                       % the constants are one folder up
zaan_constants;

Q_LSB = N_ch * C_M * V_FS / 2^N_bits;
V_REF = alpha * V_FS / 2;
lsb_u = 2 * C_u * V_REF / Q_LSB;     % LSB per unit capacitor
tail  = halving_tail(lsb_u);

n_tau_search = 3.7;                  % the short wait of 23 Nov [tau]
w_search = build_weights(n_tau_search, v_os, tail, true, g_margin, d_margin);
fprintf('\nlist found by the search at %.1f tau: %s\n', n_tau_search, num2str(w_search));
fprintf('old w_design in the constants:        %s\n', num2str(w_design));

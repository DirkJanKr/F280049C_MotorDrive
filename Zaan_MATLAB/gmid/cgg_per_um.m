% ========================================================================
% CGG PER UM   gate capacitance per micrometre of width, from the gm/ID tables
% ========================================================================
% WHERE THIS FITS IN THE STORY
%   Step 16 gives the width of every CDAC switch in "unit switches". To turn
%   that into a gate load for the driver (the t5 path of step 11) you need the
%   gate capacitance per um. This script reads it from your gm/ID CSV files
%   (exported from Cadence, PDK data: NDA, never in the repo).
%   The idea:  gm = Cgg 2 pi fT,  so  Cgg / W = (gm/ID) (ID/W) / (2 pi fT).
% HOW WE GOT HERE
%   4 Dec  written to estimate the MSB switch gate load (8 Dec review: the
%          MSB gates load the driver more than the testbench assumed).
% ========================================================================
% Gate capacitance per um of width from the gm/ID CSVs: Cgg/W = (gm/ID)(ID/W) / (2 pi fT)
% Put beside the eight CSV files and click Run. Prints Cgg/W in fF/um for NMOS and PMOS.
% fT is taken in saturation, so for a switch that is fully on this is a lower estimate.
% The CSV files are PDK data (NDA): keep them out of the repo.
csvFolder = fileparts(mfilename('fullpath')); if isempty(csvFolder), csvFolder = pwd; end
devices = {'n','p'}; names = {'NMOS','PMOS'}; gmid_pts = [5 10 15];
for d = 1:2
    [L_um, A] = readPairs(fullfile(csvFolder,[devices{d} '_idwovergmid.csv']));
    [~,    B] = readPairs(fullfile(csvFolder,[devices{d} '_ftovergmid.csv']));
    fprintf('\n%s: Cgg/W in fF/um\n%10s', names{d}, 'L (um)');
    for j = 1:numel(gmid_pts), fprintf('%12s', sprintf('gm/ID=%g', gmid_pts(j))); end
    fprintf('\n');
    for k = 1:numel(L_um)
        g   = A(:,2*k-1);  idw = A(:,2*k);           % gm/ID [1/V], ID/W [A/m = uA/um]
        ft  = interp1u(B(:,2*k-1), B(:,2*k), g);     % fT [Hz] at the same gm/ID
        cgg = g .* idw ./ (2*pi*ft) * 1e9;           % F/m to fF/um
        fprintf('%10.3g', L_um(k)); fprintf('%12.3g', interp1u(g, cgg, gmid_pts)); fprintf('\n');
    end
end
function [L_um, data] = readPairs(fn)
    fid = fopen(fn,'r'); if fid < 0, error('Cannot find %s', fn); end
    header = fgetl(fid); fclose(fid);
    tokens = regexp(header,'lch=([^)]+)','tokens');
    L_um = cellfun(@(x)str2double(x{1}),tokens(1:2:end))*1e6;
    data = readmatrix(fn,'NumHeaderLines',1);
end
function y = interp1u(x, v, xq)
    [x, i] = unique(x); v = v(i);
    y = interp1(x, v, xq, 'linear', NaN);
end

function setup = ideal_setup(step_charge)
% IDEAL_SETUP   The settings of one conversion with every error switched OFF
%
% WHY
%   The rule of this whole folder: an error enters the model only in its own
%   step, where it is explained and checked. So every simulation starts from
%   an ideal conversion, and the step then switches on only the errors it is
%   about, for example:
%       setup = ideal_setup(Q_real);
%       setup.offset_charge = v_os * C_node;     % switch on the offset
%       output = one_conversion(input_charge, setup);
%
% INPUT    step_charge   the charge each step really moves [C] (n steps)
% OUTPUT   setup, a struct with these fields:
%   setup.step_charge      charge each step really moves onto the nodes [C]
%   setup.read_weight      charge the OUTPUT adds for each step [C]. Equal to
%                          step_charge means a perfectly calibrated read.
%   setup.offset_charge    fixed error at every decision [C] (n + 1 values)
%   setup.noise_charge     rms noise at every decision [C] (n + 1 values)
%   setup.settle_left      part of a step still missing at the next decision
%                          (0 = fully settled; one number, or one per step)
%   setup.precharge_noise  rms kT/C noise on every step's charge [C] (n values)

n_steps = numel(step_charge);

setup.step_charge     = step_charge;
setup.read_weight     = step_charge;
setup.offset_charge   = zeros(1, n_steps + 1);
setup.noise_charge    = zeros(1, n_steps + 1);
setup.settle_left     = 0;
setup.precharge_noise = zeros(1, n_steps);
end

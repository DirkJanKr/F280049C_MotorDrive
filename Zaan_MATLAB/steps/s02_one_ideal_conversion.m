%% ========================================================================
%  STEP 02 of 21   ONE IDEAL CONVERSION, FOLLOWED DECISION BY DECISION
%  (old name: step 1)
%  ========================================================================
%
%  WHERE WE ARE IN THE STORY
%    Step 01 gave the size of one LSB. Before we add any real-world error,
%    we check that our model of a charge-sharing conversion is right. If the
%    ideal model is wrong, every later step is wrong too.
%
%  THE QUESTION
%    Does a charge-sharing SAR, followed decision by decision, end within
%    half an LSB of the input?
%
%  HOW ONE CONVERSION WORKS, IN CHARGE
%    left = the charge still on the nodes. It starts at the input charge.
%    Decision k: the comparator gives the sign of "left" (+1 or -1).
%    Step k is connected straight or crossed, so "left" moves towards zero:
%        left = left - sign * step(k)
%    After the last step the comparator decides once more.
%    The result is the sum of the steps taken, plus half the last step.
%    (The function one_conversion.m does exactly this; later steps use it.)
%
%  CHOICES MADE HERE
%    Ideal binary steps (256, 128, ..., 1 LSB) on purpose. This step checks
%    the model; it does not choose the CDAC. That comes from step 08 on.
%    No errors, no noise.
%
%  WHAT YOU SHOULD SEE
%    A table of 10 decisions in which "left" shrinks towards zero, an error
%    below half an LSB, and for 10000 random inputs: largest error 0.500 LSB,
%    rms about 0.29 LSB (the ideal 1/sqrt(12)). CHECK OK.
%
%  WHAT THIS STEP GIVES TO THE NEXT STEPS
%    Trust in the model of one conversion (one_conversion.m).
%  ========================================================================

clear; close all; clc;
zaan_constants;
rng(1, 'twister');         % fixed random numbers: the same inputs every run

% From step 01:
C_TH  = N_ch * C_M;
Q_FS  = C_TH * V_FS;
Q_LSB = Q_FS / 2^N_bits;


%% 1) Ideal binary steps: 256, 128, ..., 1 LSB (9 steps, 10 decisions)
% A 10-bit binary SAR needs 9 steps: the first decision compares with zero
% and needs no step. 256 + 128 + ... + 1 = 511 LSB.
step_LSB = [256 128 64 32 16 8 4 2 1];
steps    = step_LSB * Q_LSB;          % the step charges [C]
n_steps  = numel(steps);              % numel = number of elements: 9


%% 2) One sample, decision by decision
Q_in   = 0.3137 * Q_FS;      % some input charge [C]
left   = Q_in;               % charge still on the nodes
Q_out  = 0;                  % what the converter reports
history = zeros(1, n_steps + 1);   % "left" before every decision, for the plot

fprintf('input charge %.2f fC (%.2f LSB)\n\n', Q_in*1e15, Q_in/Q_LSB);
fprintf(' decision   left before [fC]   sign   step [fC]   left after [fC]\n');
for k = 1 : n_steps
    history(k) = left;

    % The comparator: +1 if the charge left is zero or more, otherwise -1.
    if left >= 0
        sign_k = +1;
    else
        sign_k = -1;
    end

    % Connect step k so that the charge left moves towards zero.
    left_after = left - sign_k * steps(k);
    fprintf('%9d %18.2f %+6d %11.2f %17.2f\n', k, left*1e15, sign_k, steps(k)*1e15, left_after*1e15);

    % The converter adds the step it took.
    Q_out = Q_out + sign_k * steps(k);
    left  = left_after;
end

% The last decision: there is no step after it. The input lies in the middle
% of the last interval, so the output adds half the last step.
history(n_steps + 1) = left;
if left >= 0
    sign_k = +1;
else
    sign_k = -1;
end
Q_out = Q_out + sign_k * steps(n_steps) / 2;
fprintf('%9d %18.2f %+6d %11s\n', n_steps + 1, left*1e15, sign_k, '(no step)');
fprintf('\nresult %.2f fC, input %.2f fC, error %.3f LSB\n', Q_out*1e15, Q_in*1e15, (Q_out - Q_in)/Q_LSB);

figure; hold on; grid on;
stairs(1 : n_steps + 1, history / Q_LSB, 'LineWidth', 1.5);
plot([1 n_steps + 1], [0 0], 'k--');
xlabel('decision'); ylabel('charge left on the nodes [LSB]');
title('One conversion: the charge left moves towards zero');


%% 3) Check: 10000 inputs over the whole range
% The same conversion for 10000 random inputs at once. one_conversion.m does
% the loop of section 2 for every input; with ideal_setup no error is on.
Q_in   = (rand(1, 10000) - 0.5) * Q_FS;    % rand: uniform between 0 and 1
setup  = ideal_setup(steps);
Q_out  = one_conversion(Q_in, setup);
error_LSB = (Q_out - Q_in) / Q_LSB;
fprintf('10000 inputs: largest error %.3f LSB, rms %.3f LSB (ideal 1/sqrt(12) = %.3f)\n', ...
        max(abs(error_LSB)), std(error_LSB), 1/sqrt(12));
% (The three dots ... continue a line of code on the next line.)

if max(abs(error_LSB)) <= 0.5 + 1e-12
    disp('CHECK OK')
else
    disp('CHECK FAILED')
end

clear;
clc;
close all;

%% 1. First Calibration - Wide Conductivity Range

% Commercial meter conductivity (uS/cm)
Y1 = [282; 857; 1871; 2680; 4430;
      4580; 5090; 8900; 15700; 16990];

% Arduino resistance measurements (Ohms)
% NaN indicates unavailable measurements
R_meas1 = [
    9300       9158       8997;
    6064       6232.08    6227.11;
    4873.26    5038.40    5114.66;
    4361.46    4590.60    4639.98;
    3767.91    4044.51    4222.95;
    3900.22    4077       4240.47;
    4137.83    4135.65    4205.45;
    3131.25    3210.91    3326.04;
    3288.94    3538.04    NaN;
    3542.22    3590.45    NaN
];

% Use only complete experimental measurements
valid1 = all(isfinite(R_meas1), 2);

R_avg1 = mean(R_meas1(valid1,:), 2);
G1 = 1e6 ./ R_avg1;

Y1_plot = Y1(valid1);

% Original calibration results
a1 = 74.292685;
b1 = -10974.124319;
R2_1 = 0.578687;

% Original regression line
G_fit1 = linspace(min(G1), max(G1), 200);
Y_fit1 = a1*G_fit1 + b1;

%% 2. Display First Calibration Results

fprintf('\nFIRST CALIBRATION\n');
fprintf('----------------------------\n');

fprintf('a = %.6f\n', a1);
fprintf('b = %.6f\n', b1);
fprintf('R-squared = %.4f\n', R2_1);

fprintf('Conductivity = %.6f*G %+.6f\n', a1, b1);

%% 3. Figure 1 - First Calibration

figure;

scatter(G1, Y1_plot, 60, 'b', 'filled');
hold on;

plot(G_fit1, Y_fit1, 'r', 'LineWidth', 2);

xlabel('Arduino Conductance (\muS)');
ylabel('Conductivity (\muS/cm)');

title({'First Conductivity Calibration', ...
       sprintf('R^2 = %.4f', R2_1)});

legend('Experimental Data (Complete Rows)', ...
       'Original Linear Model', ...
       'Location', 'northwest');

grid on;

%% 4. Second Calibration - Narrower Range

% Commercial meter conductivity (uS/cm)
Y2 = [212; 492; 872; 990; 1272;
      1541; 1846; 2530; 2780; 3960; 5190];

% Arduino resistance measurements (Ohms)
R_meas2 = [
    8866.79    9023.77    8968.85;
    6527.58    6611.16    6608.63;
    5487.32    5558.61    5568.14;
    5348.02    5324.53    5331.58;
    4666.98    4955.61    5003.85;
    4490.08    4730.17    4800.42;
    4658.43    4660.23    4541.38;
    3915.24    4094.35    4240.47;
    3392.23    3748.80    3496.23;
    2810.81    2890.77    2991.34;
    2846.74    2654.14    2664.01
];

%% 5. Calculate Average Resistance

R_avg2 = mean(R_meas2, 2);

%% 6. Calculate Conductance (uS)

G2 = 1e6 ./ R_avg2;

%% 7. Construct Linear Model Matrix

% Model: Conductivity = a*G + b

X2 = [G2, ones(length(G2), 1)];

%% 8. Least Squares Solution

theta2 = X2 \ Y2;

a2 = theta2(1);
b2 = theta2(2);

%% 9. Predicted Conductivity

Y_pred2 = X2 * theta2;

%% 10. Calculate R-squared

SS_res2 = sum((Y2 - Y_pred2).^2);
SS_tot2 = sum((Y2 - mean(Y2)).^2);

R2_2 = 1 - SS_res2 / SS_tot2;

%% 11. Calculate RMSE

RMSE2 = sqrt(mean((Y2 - Y_pred2).^2));

%% 12. Display Second Calibration Results

fprintf('\nSECOND CALIBRATION\n');
fprintf('----------------------------\n');

fprintf('a = %.6f\n', a2);
fprintf('b = %.6f\n', b2);
fprintf('R-squared = %.4f\n', R2_2);
fprintf('RMSE = %.2f uS/cm\n', RMSE2);

fprintf('\nCalibration Model:\n');
fprintf('Conductivity = %.6f*G %+.6f\n', a2, b2);

Results2 = table(Y2, R_avg2, G2, ...
    Y_pred2, Y2-Y_pred2, ...
    'VariableNames', ...
    {'MeasuredConductivity', ...
     'AverageResistance', ...
     'Conductance', ...
     'PredictedConductivity', ...
     'Error'});

disp(Results2);

%% 13. Figure 2 - Second Calibration

G_fit2 = linspace(min(G2), max(G2), 200);
Y_fit2 = a2*G_fit2 + b2;

figure;

scatter(G2, Y2, 60, 'b', 'filled');
hold on;

plot(G_fit2, Y_fit2, 'r', 'LineWidth', 2);

xlabel('Arduino Conductance (\muS)');
ylabel('Conductivity (\muS/cm)');

title({'Second Conductivity Calibration', ...
       sprintf('R^2 = %.4f', R2_2)});

legend('Experimental Data', ...
       'Linear Model', ...
       'Location', 'northwest');

grid on;

%% 14. Compare Calibration Models

fprintf('\nCALIBRATION COMPARISON\n');
fprintf('----------------------------\n');

fprintf('First Calibration R2: %.4f\n', R2_1);
fprintf('Second Calibration R2: %.4f\n', R2_2);

fprintf('Improvement in R2: %.4f\n', R2_2-R2_1);

Comparison = table( ...
    [1;2], ...
    [a1;a2], ...
    [b1;b2], ...
    [R2_1;R2_2], ...
    [NaN;RMSE2], ...
    'VariableNames', ...
    {'Calibration', 'Slope', 'Intercept', ...
     'R_squared', 'RMSE'});

disp(Comparison);
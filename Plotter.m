
clear;
clc;
close all;

set(groot,'DefaultFigureVisible','on');

%% 1. Experiment Information

% Change this number for each experiment
trialNumber = 1;

experimentTime = 120; % seconds

%% 2. Serial Connection

port = "COM3";
baud = 115200;

s = serialport(port,baud);
s.Timeout = 2;

configureTerminator(s,"LF");

flush(s);


%% 3. Controller Parameters

Csource = 650;
Cinitial = 1200;
Cref = 700;

PWMmin = 0;
minActivePWM = 10;
PWMmax = 70;

% Original proportional controller
% Kp = 0.14;
% Ki = 0;

% Current PI controller
Kp = 0.05;
Ki = 0.005;
Kd = 0;

Ts = 1;

% Arduino five-minute cutoff
arduinoTimeout = 300;


%% 4. Theoretical Controller Variables

integral = 0;

proportionalTerm = 0;
integralTerm = 0;

theoreticalOutput = 0;
theoreticalPWM = 0;

previousArduinoTime = NaN;

initialized = false;

t0 = NaN;


%% 5. Create Experiment Folder

folder = sprintf('PI_Experiment_%d_%s', ...
    trialNumber, ...
    datestr(now,'yyyymmdd_HHMMSS'));

mkdir(folder);

filename = fullfile(folder,'PI_Data.csv');

variableNames = {
    'Time'
    'Arduino_Time'
    'Conductivity'
    'Arduino_Output'
    'Reference'
    'Error'
    'Arduino_PWM'
    'Theoretical_Output'
    'Theoretical_PWM'
    'Proportional_Term'
    'Integral_Term'
    'Reinitialized'
};

data = zeros(0,12);

T = array2table(data, ...
    'VariableNames',variableNames);

writetable(T,filename);


%% 6. Create Live Figure

fig = figure( ...
    'Name',sprintf('PI Controller - Trial %d',trialNumber), ...
    'NumberTitle','off', ...
    'Color','w', ...
    'Visible','on', ...
    'Position',[100 100 1250 800]);

layout = tiledlayout(fig,2,2);

layout.TileSpacing = 'compact';
layout.Padding = 'compact';

title(layout, ...
    sprintf('PI Conductivity Controller - Trial %d', ...
    trialNumber), ...
    'FontSize',16, ...
    'Color','k');


%% Plot Colors

blue = [0.00 0.35 0.80];
red = [0.85 0.10 0.10];
orange = [0.90 0.45 0.05];
green = [0.10 0.55 0.25];
black = [0.00 0.00 0.00];


%% 7. Plot 1 - Conductivity vs Reference

ax1 = nexttile(layout,1);

hold(ax1,'on');

hC = animatedline(ax1, ...
    'Color',blue, ...
    'LineWidth',2);

hRef = yline(ax1,Cref,'--', ...
    'Color',red, ...
    'LineWidth',1.8);

xlabel(ax1,'Time (s)');
ylabel(ax1,'Conductivity (\muS/cm)');

title(ax1,'Simulated Conductivity vs Reference');

legend(ax1,[hC hRef], ...
    'Potentiometer Measurement', ...
    'Reference', ...
    'Location','best');

ylim(ax1,[600 1250]);
xlim(ax1,[0 10]);

grid(ax1,'on');


%% 8. Plot 2 - Theoretical vs Arduino PWM

ax2 = nexttile(layout,2);

hold(ax2,'on');

hPWM = animatedline(ax2, ...
    'Color',blue, ...
    'LineWidth',2.5);

hPWMTheory = animatedline(ax2, ...
    'Color',red, ...
    'LineWidth',1.8, ...
    'LineStyle','--', ...
    'Marker','o', ...
    'MarkerSize',3);

yline(ax2,PWMmax,'--', ...
    'Maximum PWM', ...
    'Color',[0.4 0.4 0.4], ...
    'HandleVisibility','off');

xlabel(ax2,'Time (s)');
ylabel(ax2,'PWM Command');

title(ax2,'Theoretical vs Arduino PWM');

legend(ax2,[hPWM hPWMTheory], ...
    'Arduino PWM', ...
    'Theoretical PWM', ...
    'Location','best');

ylim(ax2,[-5 80]);
xlim(ax2,[0 10]);

grid(ax2,'on');


%% 9. Plot 3 - Conductivity Error

ax3 = nexttile(layout,3);

hold(ax3,'on');

hError = animatedline(ax3, ...
    'Color',blue, ...
    'LineWidth',2);

yline(ax3,0,'--', ...
    'Zero Error', ...
    'Color',red, ...
    'LineWidth',1.5);

xlabel(ax3,'Time (s)');
ylabel(ax3,'Error (\muS/cm)');

title(ax3,'Conductivity Error vs Time');

ylim(ax3,[-60 520]);
xlim(ax3,[0 10]);

grid(ax3,'on');


%% 10. Plot 4 - PI Controller Contributions

ax4 = nexttile(layout,4);

hold(ax4,'on');

hP = animatedline(ax4, ...
    'Color',blue, ...
    'LineWidth',2);

hI = animatedline(ax4, ...
    'Color',orange, ...
    'LineWidth',2);

hOutput = animatedline(ax4, ...
    'Color',black, ...
    'LineWidth',2);

hTheoryOutput = animatedline(ax4, ...
    'Color',green, ...
    'LineWidth',1.8, ...
    'LineStyle','--');

xlabel(ax4,'Time (s)');
ylabel(ax4,'Controller Output (PWM Units)');

title(ax4,'PI Controller Contributions');

legend(ax4, ...
    [hP hI hOutput hTheoryOutput], ...
    'Proportional Term', ...
    'Integral Term', ...
    'Arduino PI Output', ...
    'Theoretical PI Output', ...
    'Location','best');

ylim(ax4,[-5 80]);
xlim(ax4,[0 10]);

grid(ax4,'on');


%% 11. Format All Axes

axesList = [ax1 ax2 ax3 ax4];

for k = 1:length(axesList)

    ax = axesList(k);

    ax.Color = 'w';

    ax.XColor = 'k';
    ax.YColor = 'k';

    ax.FontSize = 11;

    ax.Title.Color = 'k';
    ax.XLabel.Color = 'k';
    ax.YLabel.Color = 'k';

    ax.GridColor = [0.6 0.6 0.6];
    ax.GridAlpha = 0.25;

    ax.Box = 'on';

end

drawnow;


%% 12. Acquisition Instructions

fprintf('\n====================================\n');
fprintf('PI CONTROLLER - EXPERIMENT %d\n',trialNumber);
fprintf('====================================\n');

fprintf('Kp = %.4f\n',Kp);
fprintf('Ki = %.4f\n',Ki);
fprintf('Kd = %.4f\n',Kd);
fprintf('Reference = %.2f uS/cm\n',Cref);

fprintf('\nWaiting for Arduino data...\n');

fprintf(['For independent validation from zero, ' ...
    'start below 700 uS/cm.\n\n']);


%% 13. Live Data Acquisition

timerStart = tic;

while toc(timerStart) < experimentTime

    if ~isgraphics(fig)
        break;
    end

    if s.NumBytesAvailable > 0

        %% Read Arduino Serial Data

        line = readline(s);

        values = sscanf(char(line), ...
            '%f,%f,%f,%f,%f,%f');

        if numel(values) ~= 6 || ...
                ~all(isfinite(values))

            continue;

        end


        %% Extract Measurements

        arduinoTime = values(1)/1000;

        conductivity = values(2);
        arduinoOutput = values(3);
        reference = values(4);
        err = values(5);
        arduinoPWM = values(6);


        %% Initialize Time

        if isnan(t0)

            t0 = arduinoTime;

        end

        time = arduinoTime - t0;


        %% Calculate Sampling Interval

        if isnan(previousArduinoTime)

            dt = Ts;

        else

            dt = arduinoTime - previousArduinoTime;

        end


        %% Detect Missing Samples or Reset

        missingSample = false;

        if ~isnan(previousArduinoTime)

            if dt <= 0 || abs(dt-Ts) > 0.2

                missingSample = true;

            end

        end

        % Stop if Arduino was reset during acquisition
        if ~isnan(previousArduinoTime) && dt <= 0

            warning('Arduino reset detected.');

            break;

        end

        previousArduinoTime = arduinoTime;


        %% Arduino Timeout Condition

        withinTime = ...
            arduinoTime < arduinoTimeout;


        %% Reset Initialization Flag

        reinitialized = false;


        %% 14. Theoretical PI Controller

        if err > 0 && withinTime

            % Proportional contribution
            proportionalTerm = Kp * err;


            % Calculate anti-windup limit
            if Ki > 0

                integralLimit = max(0, ...
                    (PWMmax-proportionalTerm)/Ki);

            else

                integralLimit = 0;

            end


            % NEW:
            % Initialize integral using first
            % available Arduino output if needed

            if ~initialized || missingSample

                if Ki > 0

                    integral = ...
                        (arduinoOutput ...
                        - proportionalTerm)/Ki;

                    integral = max(0, ...
                        min(integral,integralLimit));

                else

                    integral = 0;

                end

                initialized = true;

                % This sample is not an independent
                % prediction because Arduino output
                % was used to initialize the integral

                reinitialized = true;

            else

                % Independently accumulate error

                candidateIntegral = ...
                    integral + err * dt;

                % Apply anti-windup

                integral = max(0, ...
                    min(candidateIntegral, ...
                    integralLimit));

            end


            %% Calculate Integral Contribution

            integralTerm = Ki * integral;


            %% Total Theoretical PI Output

            theoreticalOutput = ...
                proportionalTerm + integralTerm;


            %% Controller Saturation

            theoreticalOutput = max(0, ...
                min(theoreticalOutput,PWMmax));


            %% Convert to Integer PWM

            theoreticalPWM = ...
                fix(theoreticalOutput);

            theoreticalPWM = ...
                max(minActivePWM, ...
                min(theoreticalPWM,PWMmax));


        else

            %% Reset Controller Below Reference

            integral = 0;

            proportionalTerm = 0;
            integralTerm = 0;

            theoreticalOutput = 0;
            theoreticalPWM = 0;

            initialized = true;

        end


        %% 15. Store Experimental Data

        data(end+1,:) = [
            time
            arduinoTime
            conductivity
            arduinoOutput
            reference
            err
            arduinoPWM
            theoreticalOutput
            theoreticalPWM
            proportionalTerm
            integralTerm
            double(reinitialized)
        ]';


        %% 16. Update Plots

        % Conductivity
        addpoints(hC,time,conductivity);

        % Arduino and theoretical PWM
        addpoints(hPWM,time,arduinoPWM);

        addpoints(hPWMTheory, ...
            time,theoreticalPWM);

        % Conductivity error
        addpoints(hError,time,err);

        % Individual PI contributions
        addpoints(hP,time,proportionalTerm);

        addpoints(hI,time,integralTerm);

        % Total controller outputs
        addpoints(hOutput,time,arduinoOutput);

        addpoints(hTheoryOutput, ...
            time,theoreticalOutput);


        %% 17. Automatically Adjust Time Axis

        % Show collected data instead of leaving
        % the entire 120-second axis empty

        xMax = max(10,ceil(time/5)*5);

        for k = 1:length(axesList)

            xlim(axesList(k),[0 xMax]);

        end

        drawnow;


        %% 18. Print Live Results

        fprintf(['Time: %6.1f s | ' ...
            'C: %8.2f | ' ...
            'Error: %7.2f | ' ...
            'P: %6.2f | ' ...
            'I: %6.2f | ' ...
            'Arduino PWM: %3.0f | ' ...
            'Theory PWM: %3.0f\n'], ...
            time,conductivity,err, ...
            proportionalTerm,integralTerm, ...
            arduinoPWM,theoreticalPWM);


        %% 19. Continuously Save Data

        T = array2table(data, ...
            'VariableNames',variableNames);

        writetable(T,filename);

    end

    drawnow;

    pause(0.02);

end


%% 20. Close Serial Connection

clear s;


%% 21. Verify Collected Data

if isempty(data)

    warning('No valid Arduino data collected.');

    return;

end

T = array2table(data, ...
    'VariableNames',variableNames);


%% 22. Calculate Validation Errors

T.Controller_Error = ...
    T.Arduino_Output - T.Theoretical_Output;

T.PWM_Error = ...
    T.Arduino_PWM - T.Theoretical_PWM;


% Exclude samples initialized from Arduino output

valid = ...
    isfinite(T.Theoretical_Output) & ...
    T.Reinitialized == 0;


% Separate validation during active control

activeValid = valid & T.Error > 0 & ...
    T.Arduino_Time < arduinoTimeout;


%% Overall Controller RMSE

if any(valid)

    controllerRMSE = sqrt(mean( ...
        T.Controller_Error(valid).^2));

    pwmRMSE = sqrt(mean( ...
        T.PWM_Error(valid).^2));

    maxControllerError = max(abs( ...
        T.Controller_Error(valid)));

else

    controllerRMSE = NaN;
    pwmRMSE = NaN;
    maxControllerError = NaN;

end


%% Active Controller RMSE

if any(activeValid)

    activeControllerRMSE = sqrt(mean( ...
        T.Controller_Error(activeValid).^2));

    activePWM_RMSE = sqrt(mean( ...
        T.PWM_Error(activeValid).^2));

else

    activeControllerRMSE = NaN;
    activePWM_RMSE = NaN;

end


%% 23. Find Pump Shutdown

% Find transition from active PWM to zero PWM

shutdownIndex = find( ...
    T.Arduino_PWM(1:end-1) > 0 & ...
    T.Arduino_PWM(2:end) == 0 & ...
    T.Error(2:end) <= 0, ...
    1,'first');

if ~isempty(shutdownIndex)

    shutdownIndex = shutdownIndex + 1;

    shutdownTime = T.Time(shutdownIndex);

    shutdownConductivity = ...
        T.Conductivity(shutdownIndex);

    shutdownDeviation = ...
        abs(shutdownConductivity-Cref) ...
        / Cref * 100;

else

    shutdownTime = NaN;
    shutdownConductivity = NaN;
    shutdownDeviation = NaN;

end


%% 24. Display Results

fprintf('\n====================================\n');
fprintf('PI CONTROLLER - TRIAL %d RESULTS\n', ...
    trialNumber);
fprintf('====================================\n');

fprintf('Kp: %.4f\n',Kp);
fprintf('Ki: %.4f\n',Ki);

fprintf('Reference: %.2f uS/cm\n',Cref);

fprintf('Maximum conductivity: %.4f uS/cm\n', ...
    max(T.Conductivity));

fprintf('Minimum conductivity: %.4f uS/cm\n', ...
    min(T.Conductivity));

fprintf('Maximum Arduino PWM: %.0f\n', ...
    max(T.Arduino_PWM));

fprintf('Maximum PI output: %.4f\n', ...
    max(T.Arduino_Output));

fprintf('\n--- Shutdown Results ---\n');

fprintf('Shutdown time: %.2f s\n', ...
    shutdownTime);

fprintf('Shutdown conductivity: %.4f uS/cm\n', ...
    shutdownConductivity);

fprintf('Deviation from reference: %.4f %%\n', ...
    shutdownDeviation);

fprintf('\n--- Controller Validation ---\n');

fprintf('Controller RMSE: %.6f PWM units\n', ...
    controllerRMSE);

fprintf('PWM RMSE: %.6f PWM units\n', ...
    pwmRMSE);

fprintf('Active controller RMSE: %.6f\n', ...
    activeControllerRMSE);

fprintf('Active PWM RMSE: %.6f\n', ...
    activePWM_RMSE);

fprintf('Maximum controller difference: %.6f\n', ...
    maxControllerError);

fprintf('Total samples: %d\n',height(T));

fprintf('Validated samples: %d\n',sum(valid));

fprintf('Active validated samples: %d\n', ...
    sum(activeValid));

fprintf('Reinitialized samples: %d\n', ...
    sum(T.Reinitialized));

fprintf('Recorded duration: %.2f s\n', ...
    T.Time(end));


%% 25. Create Results Summary

summary = table( ...
    trialNumber, ...
    max(T.Conductivity), ...
    min(T.Conductivity), ...
    max(T.Arduino_PWM), ...
    shutdownTime, ...
    shutdownConductivity, ...
    shutdownDeviation, ...
    controllerRMSE, ...
    pwmRMSE, ...
    activeControllerRMSE, ...
    activePWM_RMSE, ...
    sum(valid), ...
    sum(activeValid), ...
    'VariableNames',{ ...
    'Trial', ...
    'Max_Conductivity', ...
    'Min_Conductivity', ...
    'Max_PWM', ...
    'Shutdown_Time', ...
    'Shutdown_Conductivity', ...
    'Shutdown_Deviation_Percent', ...
    'Controller_RMSE', ...
    'PWM_RMSE', ...
    'Active_Controller_RMSE', ...
    'Active_PWM_RMSE', ...
    'Validated_Samples', ...
    'Active_Validated_Samples'});


%% 26. Save Data

writetable(T,filename);

writetable(summary, ...
    fullfile(folder,'Experiment_Summary.csv'));

save(fullfile(folder,'PI_Experiment.mat'), ...
    'T','summary','Kp','Ki','Kd','Ts', ...
    'Csource','Cinitial','Cref', ...
    'PWMmax','minActivePWM');


%% 27. Save Figures

if isgraphics(fig)

    finalTime = max(5,T.Time(end));

    for k = 1:length(axesList)

        xlim(axesList(k),[0 finalTime]);

    end

    drawnow;

    savefig(fig, ...
        fullfile(folder,'PI_Experiment.fig'));

    exportgraphics(layout, ...
        fullfile(folder,'PI_Experiment.png'), ...
        'Resolution',300, ...
        'BackgroundColor','white');

    exportgraphics(ax1, ...
        fullfile(folder,'Conductivity.png'), ...
        'Resolution',300);

    exportgraphics(ax2, ...
        fullfile(folder,'PWM_Comparison.png'), ...
        'Resolution',300);

    exportgraphics(ax3, ...
        fullfile(folder,'Conductivity_Error.png'), ...
        'Resolution',300);

    exportgraphics(ax4, ...
        fullfile(folder,'PI_Contributions.png'), ...
        'Resolution',300);

end


%% 28. Final Message

fprintf('\nExperiment completed.\n');

fprintf('Results saved in:\n');

disp(fullfile(pwd,folder));

disp('Disable physical pump after testing.');

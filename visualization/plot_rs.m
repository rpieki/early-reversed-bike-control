function plot_rs(trial, rate, absolute, twoD)
    % Plots roll and steering angles (or rates) with event markers for a trial.
    % Absolute equals true plots the absolute values. 
    % twoD equals true uses 2D calculated angles instead of 3D ones.
    
    if nargin < 2 || isempty(rate)
        rate = false;
    end

    if nargin < 3 || isempty(absolute)
        absolute = false;
    end

    if nargin < 4 || isempty(twoD)
        twoD = false;
    end
    
    name = trial.trial_name;
    
    fs = trial.sampling_frequency;
    r = trial.signals.roll;
    s = trial.signals.steering;
    text = "Angle (deg)";

    launch = trial.events_verified.launch_idx;
    feetup = trial.events_verified.feetup_idx;
    stop   = trial.events_verified.stop_idx;

    if twoD
        r = trial.signals.roll_2d;
        s = trial.signals.steering_2d;
    end
    
    if rate 
        r = calculate_derivative(r, fs, 1, false);
        s = calculate_derivative(s, fs, 1, false);
        text = "Rate (deg/s)";
    end

    if absolute 
        r = abs(r);
        s = abs(s);
    end
       
    figure('Name', name);
    
    plot(r, 'DisplayName', 'Roll');
    hold on
    plot(s, 'DisplayName', 'Steering');
    xline(launch, 'b', 'HandleVisibility', 'off')
    xline(feetup, 'g', 'HandleVisibility', 'off')
    xline(stop, 'r', 'HandleVisibility', 'off')
    hold off

    legend('Interpreter', 'none');
        
    title(name, 'Interpreter', 'none');
    xlabel('Frame');
    ylabel(text);
    grid on;
end
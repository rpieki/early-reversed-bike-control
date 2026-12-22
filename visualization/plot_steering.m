function plot_steering(trial, rate)
    % Plots the 2D steering angle (or rate) for a trial from data.
    
    if nargin < 2 || isempty(rate)
        rate = false;
    end
    
    name = trial.trial_name;
    s = calculate_steering(trial);

    if rate 
        s = calculate_derivative(s, 250, 1, false);
        text = "Steering Rate (deg/s)";
    else
        text = "Steering Angle (deg)";
    end

    plot_series(s, 250, name, text)
end
function plot_roll(trial, rate)
    % Plots the 2D roll angle (or rate) for a trial from data.

    if nargin < 2 || isempty(rate)
        rate = false;
    end
    
    name = trial.trial_name;
    s = calculate_roll(trial);

    if rate 
        s = calculate_derivative(s, 250, 1, false);
        text = "Roll Rate (deg/s)";
    else
        text = "Roll Angle (deg)";
    end

    plot_series(s, 250, name, text)
end
function plot_markers(trial, markers, dim, derivative, absolute)
    % Plots one or more markers, e.g. "HM" or ["HM", "Back"].
    % dim specifies the dimension (1,2,3; default 1) or norm (2D/3D-norm with 1:2/1:3).
    % derivative specifices position (0, default), rate (1) and acceleration (2).
    % absolute true plots absolute values (default false).


    if nargin < 3 || isempty(dim)
        dim = 1;
    end
    if nargin < 4 || isempty(derivative)
        derivative = 0;
    end
    if nargin < 5 || isempty(absolute)
        absolute = false;
    end

    name = trial.trial_name;
    fs = trial.sampling_frequency;
    
    launch  = trial.events_verified.launch_idx;
    feetup  = trial.events_verified.feetup_idx;
    stop    = trial.events_verified.stop_idx;
    ceiling = trial.events_custom.stop6500mm;

    figure('Name', name);
    hold on;

    markers = string(markers);

    for m = markers
        if isfield(trial.signals, m)
            data = trial.signals.(m);
        else
            data = trial.markers.(m);
        end

        if numel(dim) == 1
            signal = data(:, dim);
        else
            signal = vecnorm(data(:, dim), 2, 2);
        end

        if derivative > 0
            signal = calculate_derivative(signal, fs, derivative, false);
        end

        if absolute
            signal = abs(signal);
        end

        plot(signal, 'DisplayName', m, 'LineWidth', 1);
    end

    xline(launch, 'b--', 'HandleVisibility', 'off');
    xline(feetup, 'g--', 'HandleVisibility', 'off');
    xline(stop, 'r', 'HandleVisibility', 'off');
    xline(ceiling, 'r--', 'HandleVisibility', 'off');

    legend('Interpreter', 'none');
    title(name, 'Interpreter', 'none');
    xlabel('Frame');
    if derivative == 1
        ylabel('Rate');
    elseif derivative == 2
        ylabel('Acceleration');
    else
        ylabel('Position');
    end
    grid on;
    hold off;
end
function times = calculate_time(trial, final)
    % Calculates the complete trial time if final equals true.
    % Otherwise it gives the time steps.

    if nargin < 2 || isempty(final)
        final = true;
    end
    
    fs = trial.sampling_frequency;

    frames = size(get_marker(trial.markers, "Back", 2), 1);
    times  = frames2time(1:frames, fs);

    if final
        times = times(end);
    end
end
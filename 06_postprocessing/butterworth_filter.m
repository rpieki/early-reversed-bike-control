function trial = butterworth_filter(trial, fs, fc, target_markers)
    % Applies a 4th-order zero-phase low-pass Butterworth filter.
    %   fs : sampling frequency in Hz
    %   fc : cutoff frequency in Hz

    if nargin < 4 || isempty(target_markers)
        target_markers = fieldnames(trial.markers);
    end
    
    order = 4;
    [b, a] = butter(order, fc/(fs/2), 'low');

    for m = 1:numel(target_markers)
        name = target_markers(m);
        if ~isfield(trial.markers, name)
            fprintf("  Marker %s missing in %s", name, trial.trial_name)
            continue; 
        end
        trial.markers.(name) = filtfilt(b, a, trial.markers.(name));
    end
end
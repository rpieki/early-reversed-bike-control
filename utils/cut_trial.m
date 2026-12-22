function trial = cut_trial(trial, start, stop)
    % Cuts marker of trial with specified cut points.
    %   start/stop : frame (integer) or pre-defined frames (start, launch, feetup, stop)

    if strcmp(start, "launch")
        start = trial.events_verified.launch_idx;
    elseif strcmp(start, "feetup")
        start = trial.events_verified.feetup_idx;
    end

    if strcmp(stop, "launch")
        stop = trial.events_verified.launch_idx;
    elseif strcmp(stop, "feetup")
        stop = trial.events_verified.feetup_idx;
    elseif strcmp(stop, "stop")
        stop = trial.events_verified.stop_idx;
    elseif strcmp(stop, "stop6500mm")
        stop = trial.events_custom.stop6500mm;
    else
        stop = start + stop;
    end
    
    if start < 0
        start = stop + start;
        if start < 1
            start = 1;
        end
    end

    marker_names = fieldnames(trial.markers);
    
    [total_frames, ~] = size(trial.markers.(marker_names{1}));
    stop  = min(total_frames, stop);

    % Slice marker timeseries
    for m = 1:numel(marker_names)
        name = marker_names{m};
        trial.markers.(name) = trial.markers.(name)(start:stop, :);
    end

    % Slice signals if present
    if isfield(trial, 'signals') && ~isempty(trial.signals)
        signal_names = fieldnames(trial.signals);
        for s = 1:numel(signal_names)
            name = signal_names{s};
            trial.signals.(name) = trial.signals.(name)(start:stop, :);
        end
    end

    % check when looking at special areas, e.g. start of the trial to
    % launch for baseline calculations
    if stop - start < 2
        for m = 1:numel(marker_names)
            name = marker_names{m};
            trial.markers.(name) = [trial.markers.(name); trial.markers.(name)];
        end
        if isfield(trial, 'signals') && ~isempty(trial.signals)
            signal_names = fieldnames(trial.signals);
            for s = 1:numel(signal_names)
                name = signal_names{s};
                trial.signals.(name) = [trial.signals.(name); trial.signals.(name)];
            end
        end
    end
end
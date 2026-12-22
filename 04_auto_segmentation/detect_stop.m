function stops = detect_stop(subject_data, feetups, fz_threshold)
    % Determines the trial end.
    % Stops when a foot touches the ground after feetup.
    % Falls back to the end of the trial if feet stay up throughout.
    
    num_trials = numel(subject_data.trials);
    stops = nan(num_trials, 1);

    for t = 1:num_trials
        feetup = feetups(t);
        marker_data = subject_data.trials(t).markers;
        y = get_marker(marker_data, "Back", 2);
        num_frames = numel(y);

        % Success/Failue Logic
        if isnan(feetup)
            stops(t) = num_frames;
            continue;
        end

        frz = get_marker(marker_data, "FR", 3);
        flz = get_marker(marker_data, "FL", 3);
        % Find first frame after lifting feet where either foot hits the ground
        is_down = (frz < fz_threshold) | (flz < fz_threshold);
        down_idx = find(is_down(feetup:end), 1, 'first');
        
        if isempty(down_idx)
            stops(t) = num_frames;
        else
            stops(t) = feetup + down_idx - 1;
        end
    end
end
function custom_stop_idx = add_custom_stop(trial, custom_threshold)
    % Calculates a new trial stop index based on a custom distance threshold.
    % This custom stop is bound by the final stop index
            
    feetup_idx = trial.events_verified.feetup_idx;
    stop_idx = trial.events_verified.stop_idx;
    
    % cut y component of back marker
    y_trajectory = trial.markers.Back(:, 2);
    y_segment = y_trajectory(feetup_idx:stop_idx);
    
    % calculate distance relative to the feetup position
    distance_from_launch = y_segment - y_segment(1);
    
    % Find the first frame where the custom threshold is crossed
    relative_custom_stop_idx = find(distance_from_launch >= custom_threshold, 1, 'first');
    
    if ~isempty(relative_custom_stop_idx)
        % successfully crossed the custom threshold before putting a foot down or trial stopped
        custom_stop_idx = feetup_idx + relative_custom_stop_idx - 1;
    else
        % rider put their foot down or trial stopped before reaching the custom threshold
        custom_stop_idx = stop_idx;
    end
end


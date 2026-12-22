function nan_results = count_nan(s_data, target_markers)
    % Counts NaN frames per marker per trial for a single subject.

    nan_results = struct();

    num_trials = numel(s_data.trials);
    for t = 1:num_trials
        trial      = s_data.trials(t);
        trial_name = trial.trial_name;
        markers    = fieldnames(trial.markers);

        nan_results(t).trial_name  = trial_name;
        nan_results(t).markers    = struct();

        for m = 1:numel(markers)
            name = markers{m};
            
            if ~isempty(target_markers) && ~ismember(name, target_markers)
                continue;
            end

            trajectory = trial.markers.(name);

            num_frames = size(trajectory, 1);
            nan_count  = sum(any(isnan(trajectory), 2));
            nan_frames = find(any(isnan(trajectory), 2));

            nan_results(t).markers.(name).nan_count  = nan_count;
            nan_results(t).markers.(name).nan_frames = nan_frames;
            nan_results(t).markers.(name).num_frames = num_frames;
            nan_results(t).markers.(name).nan_pct    = 100 * nan_count / num_frames;
        end
    end
end
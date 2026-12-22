function deviation_results = detect_deviation(s_data_raw, s_data_processed, threshold_mm, target_markers)
    % Detects frames where processed trajectory deviates from raw beyond threshold.
    % Only checks frames where both raw and processed are valid (non-NaN).

    deviation_results = struct();
    num_trials        = numel(s_data_raw.trials);

    for t = 1:num_trials
        trial_raw       = s_data_raw.trials(t);
        trial_processed = s_data_processed.trials(t);
        trial_name      = trial_raw.trial_name;
        markers         = fieldnames(trial_raw.markers);

        deviation_results(t).trial_name = trial_name;
        deviation_results(t).markers    = struct();

        for m = 1:numel(markers)
            name = markers{m};

            if ~isempty(target_markers) && ~ismember(name, target_markers)
                continue;
            end
            if ~isfield(trial_processed.markers, name); continue; end

            raw  = trial_raw.markers.(name);
            proc = trial_processed.markers.(name);

            n          = min(size(raw, 1), size(proc, 1));
            both_valid = ~any(isnan(raw(1:n,:)), 2) & ~any(isnan(proc(1:n,:)), 2);

            deviations             = nan(n, 1);
            diff_vals              = proc(1:n,:) - raw(1:n,:);
            deviations(both_valid) = sqrt(sum(diff_vals(both_valid,:) .^ 2, 2));

            dev_frames = find(deviations > threshold_mm);

            deviation_results(t).markers.(name).num_devs   = numel(dev_frames);
            deviation_results(t).markers.(name).dev_frames = dev_frames;
            deviation_results(t).markers.(name).dev_values = deviations(dev_frames);
        end
    end
end
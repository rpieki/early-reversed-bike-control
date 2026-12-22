function s_data = detect_missing_marker(s_data, relevant_markers)
    % Identifies which required markers are missing from each trial.
    
    num_trials = numel(s_data.trials);
    for t = 1:num_trials 
        % get the markers that are present in the trial
        existing_markers = fieldnames(s_data.trials(t).markers);
        % check for missing markers
        missing_markers = setdiff(relevant_markers, existing_markers);

        if ~isempty(missing_markers)
            trial_id = s_data.trials(t).metadata.identifier;
            fprintf(2, '  Missing Markers in %s: %s\n', trial_id, missing_markers{:});
        end
    end
end
function s_data = solve_missing_marker(s_data, relevant_markers, missing_markers)
    % Patches missing marker data using alternative markers defined in a master CSV.

    trial_ids = string(missing_markers.trial_id);
    
    num_trials = numel(s_data.trials);
    for t = 1:num_trials
        current_id = string(s_data.trials(t).trial_name);
        match_idx = find(trial_ids == current_id);

        s_data.trials(t).missing_marker = "";

        if ~isempty(match_idx)
            % get the csv info about the missing marker and its solution
            missing_marker = string(missing_markers.missing_marker(match_idx));
            replace_marker = string(missing_markers.replacement(match_idx));
            comment = string(missing_markers.solution_comment(match_idx));

            % check if the missing marker is relevant (otherwise do not add it)
            is_relevant = any(strcmp(relevant_markers, missing_marker));

            if is_relevant
                % copy replacement marker to missing marker
                s_data.trials(t).markers.(missing_marker) = s_data.trials(t).markers.(replace_marker);
                
                % record the solution
                s_data.trials(t).missing_marker = missing_marker;
                s_data.trials(t).missing_marker_comment = comment;
                fprintf('  Solved missing marker %s in %s (%s)\n', missing_marker, current_id,  comment);
            end
        end
    end
end
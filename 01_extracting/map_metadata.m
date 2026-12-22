function subject_data = map_metadata(subject_data, trials_table)
    % Maps metadata from the master list trials.csv to trials.
    % The master list contains metadata about each protocol's trials. 

    % extract subject id string
    subject_id  = regexp(subject_data.subject, '\d+', 'match', 'once');
    % replace subject placeholder {{s}} in the c3d trial filenames from the master trials list 
    trial_filenames = strrep(trials_table.c3d_filename, '{{s}}', subject_id);

    num_trials = numel(subject_data.trials);
    is_matched = false(num_trials, 1);
    is_matched_master = false(numel(trial_filenames), 1);

    for t = 1:num_trials
        trial_name = subject_data.trials(t).trial_name;
        
        % Find corresponding row in the master list
        idx = find(strcmp(trial_filenames, trial_name), 1);
        
        % Add metadata to trial
        if ~isempty(idx)
            % convert the CSV row to a struct
            metadata = table2struct(trials_table(idx, :));
            
            % fix fields that contain placeholders or false data type
            metadata.identifier = strrep(metadata.identifier, '{{s}}', subject_id);
            metadata.c3d_filename = strrep(metadata.c3d_filename, '{{s}}', subject_id);
            metadata.subject = str2double(subject_id);
            
            % save to trial
            subject_data.trials(t).metadata = metadata;
            is_matched(t) = true;
            is_matched_master(idx) = true; 
        end
    end

    % warn about trials in data but not in master table
    if any(~is_matched)
        not_matched = {subject_data.trials(~is_matched).trial_name};
        fprintf('  Extra trial in data but not in master table: %s\n', not_matched{:});
    end

    % warn about trials in master table but missing from data
    if any(~is_matched_master)
        not_found = trial_filenames(~is_matched_master);
        fprintf('  Trial in master table but missing from data: %s\n', not_found{:});
    end
end
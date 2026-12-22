function data = get_master_events(data, masterpath)
    % Updates data with verified events from the master table.
    
    fprintf('  Getting verified trials\n');
    % load the master table
    if exist(masterpath, 'file')
        load(fullfile(masterpath, "events.mat"), 'events');
    else
        % create table with specified columns
        events = table({}, [], [], [], ...
            'VariableNames', {'trial_id', 'launch', 'feetup', 'stop'});
    end
    
    for s = 1:numel(data)
        % Get trial identifiers
        metadata_structs = [data(s).trials.metadata]; 
        trial_ids = string({metadata_structs.identifier});
        
        % identify which trials in this subject are in the master table
        [is_verified, table_row] = ismember(trial_ids, events.trial_id);
        
        if any(is_verified)
            % identify indices of matching trials for this subject
            match_indices = find(is_verified);
            
            for i = 1:numel(match_indices)
                trial_idx = match_indices(i);      % index in data(s).trials
                table_idx = table_row(trial_idx);  % index in the master table
                
                % update properties
                data(s).trials(trial_idx).is_verified = 1;
                data(s).trials(trial_idx).events_verified.launch_idx = events.launch(table_idx);
                data(s).trials(trial_idx).events_verified.feetup_idx = events.feetup(table_idx);
                data(s).trials(trial_idx).events_verified.stop_idx   = events.stop(table_idx);
            end
        end
    end
end
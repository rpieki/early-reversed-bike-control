function update_master_events(trial, masterpath)
    % Manages the master file containing only verified trials.
    
    % load or initialize table
    if exist(masterpath, 'file')
        load(fullfile(masterpath, "events.mat"), 'events');
    else
        % create table with specified columns
        events = table({}, [], [], [], ...
            'VariableNames', {'trial_id', 'launch', 'feetup', 'stop'});
    end
    
    % identify the trial
    trial_id = string(trial.metadata.identifier);
    row_idx = find(strcmp(events.trial_id, trial_id));
    
    % update Logic
    if trial.is_verified == 1
        % prepare data
        event = trial.events_verified;
        new_data = {trial_id, event.launch_idx, event.feetup_idx, event.stop_idx};
        
        if isempty(row_idx)
            % append new row
            events = [events; new_data];
        else
            % update existing row
            events(row_idx, :) = new_data;
        end
        fprintf('  [Master] Saved: %s\n', trial_id);
        
    else
        % if unverified/reset: Remove from log if it exists
        if ~isempty(row_idx)
            events(row_idx, :) = [];
            fprintf('  [Master] Removed: %s\n', trial_id);
        end
    end
    
    % save master table
    save(fullfile(masterpath, "events.mat"), 'events');
end
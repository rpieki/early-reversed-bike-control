function trials = get_trials(s_data, desired_types, keep, day, internal_order)
    % Extract the trials that match the desired type.

    metadata = [s_data.trials.metadata];
    trial_types = {metadata.type}';

    if nargin < 2 || isempty(desired_types)
        mask = false(size(trial_types));
    else
        mask = ismember(trial_types, desired_types);
    end

    if nargin < 3 || isempty(keep)
        keep = true; 
    end
    
    if nargin >= 4 && ~isempty(day)
        trial_days = [metadata.day]';
        mask = mask & ismember(trial_days, day);
    end

    if nargin >= 5 && ~isempty(internal_order)
        trial_orders = [metadata.internal_order]';
        mask = mask & ismember(trial_orders, internal_order);
    end

    if keep
        trials = s_data.trials(mask);
    else
        % If keep is false, it returns everything except the desired_types
        trials = s_data.trials(~mask);
    end
end

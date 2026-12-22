function data = get_data(data, desired_types, keep, day, internal_order)
    % Extract the trials that match the desired type.

    if nargin < 3 || isempty(keep)
        keep = true; 
    end

    if nargin < 4
        day = []; % get_trials handles empty day
    end

    if nargin < 5
        internal_order = []; % get_trials handles empty day
    end
    
    num_subjects = numel(data);

    for i = 1:num_subjects
        data(i).trials = get_trials(data(i), desired_types, keep, day, internal_order);
        
    end
end
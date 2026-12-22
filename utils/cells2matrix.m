function matrix = cells2matrix(metrics)
    % Converts nested metrics cell structure {subject}{trial} to a 2D matrix (subjects x trials).

    % Get dimensions and empty matrix
    num_subjects = numel(metrics);
    max_trials = max(cellfun(@numel, metrics));
    matrix = NaN(num_subjects, max_trials);
    
    for s = 1:num_subjects
        % get the actual trials for this subject
        current_trials = metrics{s}; 
        num_trials = numel(current_trials);
        
        % fill the matrix with the actual trials
        matrix(s, 1:num_trials) = [current_trials{:}];
    end
end
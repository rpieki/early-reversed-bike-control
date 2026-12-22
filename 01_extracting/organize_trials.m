function subject_data = organize_trials(subject_data)
    % Standardizes trial names and sorts by experimental order.

    num_trials = numel(subject_data.trials);
    
    % rename trials based on an identifier
    for t = 1:num_trials
        subject_data.trials(t).trial_name = subject_data.trials(t).metadata.identifier;
    end

    % sort trials by the true experimental order
    trial_metadata = [subject_data.trials.metadata];
    [~, sort_idx] = sort([trial_metadata.absolute_order]);
    subject_data.trials = subject_data.trials(sort_idx);
end
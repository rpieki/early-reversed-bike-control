function data = cut_data(data, start, stop)
    % Cuts a data struct with subjects.

    num_subjects = numel(data);
    for i = 1:num_subjects
        subject = data(i); 
        num_trials = numel(subject.trials);
    
        for j = 1:num_trials
            trial = subject.trials(j);   
            trial = cut_trial(trial, start, stop);
            subject.trials(j) = trial;
        end
       
        data(i) = subject;
    end
end
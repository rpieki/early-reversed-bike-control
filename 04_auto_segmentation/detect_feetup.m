function feetups = detect_feetup(subject_data, launches, fz_threshold, fz_feetup_n)
    % Identifies when the rider transitions from scooting to riding.
    % Success if both feet stay above the ground threshold for a set duration.
    % Starts searching only after a valid launch has been detected.
    
    num_trials = numel(subject_data.trials);
    feetups = nan(num_trials, 1);
    
    for t = 1:num_trials
        feetup = nan;
        feetup_counter = 0;
        launch = launches(t); % Choose launch for this trial

        if isnan(launch)
            warning("Skipping feetup detection for %s because launch is NaN", subject_data.trials(t).metadata.identifier);
            feetups(t) = nan;
            continue;
        end

        frz = get_marker(subject_data.trials(t).markers, "FR", 3);
        flz = get_marker(subject_data.trials(t).markers, "FL", 3);

        for j = launch:numel(frz)
            % Check for sustained feet up
            is_feetup = (frz(j) > fz_threshold) && (flz(j) > fz_threshold); % True (1) or False (0)
            feetup_counter = (feetup_counter + 1) * is_feetup;
        
            % Exit condition
            if feetup_counter > fz_feetup_n
                feetup = j - feetup_counter + 1;
                break;
            end
        end
       
        % Save frames
        feetups(t) = feetup;
    end
end
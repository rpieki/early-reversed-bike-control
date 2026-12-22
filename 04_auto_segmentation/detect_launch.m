function launches = detect_launch(subject_data, fs, vy_scoot, vy_launch, vy_sustain_n)
    % Identifies the start of forward movement (the push-off).
    % Requires sustained initial drift above vy_scoot followed by a committed launch at vy_launch.
    % Backtracks to the first frame of detected motion.

    cutoff = 6;  % Hz
    [b, a] = butter(2, cutoff / (fs/2), 'low');
    
    num_trials = numel(subject_data.trials);
    launches = nan(num_trials, 1);
    
    for t = 1:num_trials
        launch = nan;
        marker_data = subject_data.trials(t).markers;

        scoot_counter = 0;
        launch_counter = 0;

        vy = calculate_derivative(marker_data.Back(:, 2), fs, 1, false);
        vy = filtfilt(b, a, vy);
        vy = max(vy, 0); % ignore backward motion
        is_scooting = vy > vy_scoot;
        is_launching = vy > vy_launch;

        for j = 1:numel(vy)
            % Check for sustained initial move
            scoot_counter = (scoot_counter + 1) * is_scooting(j);
        
            % Check for sustained launch
            % Only starts counting if we have already satisfied the vy_scoot_frames
            is_valid_launch = (scoot_counter >= vy_sustain_n) && is_launching(j);
            launch_counter = (launch_counter + 1) * is_valid_launch;
        
            % Exit condition
            if launch_counter > vy_sustain_n
                launch = j - scoot_counter + 1;
                break;
            end
        end
       
        % check for errors       
        if isnan(launch)
            warning("Could not detect launch for %s", subject_data.trials(t).metadata.identifier);
        end
        % Save frames
        launches(t) = launch;
    end
end
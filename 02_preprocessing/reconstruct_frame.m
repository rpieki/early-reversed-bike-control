function s_data = reconstruct_frame(s_data, calibrations, frame_markers)
    % Fills NaN and replace outliers for frame markers using Kabsch rigid body reconstruction.
    
    num_trials = numel(s_data.trials);
    for tr = 1:num_trials
        trial = s_data.trials(tr);
        
        P_calibrated = calibrations(tr).frame;
        Q_trajectory = get_markers(trial, frame_markers, 1:3);
        num_frames   = size(Q_trajectory, 1);
        
        for f = 1:num_frames
            Q_f = Q_trajectory(f, :, :);

            % which marker are good
            nan_mask = squeeze(any(isnan(Q_f), 2))';
            if ~any(nan_mask)
                continue; 
            end

            % which marker are bad
            good_mask = ~nan_mask;
            if sum(good_mask) < 3
                % cannot kabsch reconstruct with less than three markers
                continue;
            end
            
            % apply kabsch over all good markers
            Q_good = Q_f(1, :, good_mask);
            P_good = P_calibrated(1, :, good_mask);
            [R, t] = apply_kabsch(P_good, Q_good);
            
            % predict missing or bad markers
            P_predicted = transform_system(P_calibrated, R, t, true);
            
            % replace only bad markers in the trajectory
            Q_trajectory(f, :, nan_mask) = P_predicted(1, :, nan_mask);
        end

        % write clean trajectories back to trial
        for m = 1:numel(frame_markers)
            s_data.trials(tr).markers.(frame_markers(m)) = Q_trajectory(:, :, m);
        end
    end
end


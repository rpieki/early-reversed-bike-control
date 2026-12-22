function s_data = filter_frame(s_data, calibrations, frame_markers, tolerance)
    % Identifies outliers for frame markers using exhaustive triplet search and sets them to NaN.
    %   tolerance, mm, threshold for true 3D Euclidean distance for frame being an outlier

    num_trials = numel(s_data.trials);
    for tr = 1:num_trials
        trial = s_data.trials(tr);
        
        P_calibrated = calibrations(tr).frame;
        Q_trajectory = get_markers(trial, frame_markers, 1:3);
        num_frames   = size(Q_trajectory, 1);
        num_fmarker  = numel(frame_markers);

        % get all possible marker triplets
        triplets     = nchoosek(1:num_fmarker, 3);
        num_triplets = size(triplets, 1);
        
        for f = 1:num_frames
            Q_f = Q_trajectory(f, :, :);
            
            best_good_count = -1;
            best_good_mask  = false(1, num_fmarker);
            best_error_sum    = inf;
            
            % apply kabsch to all triplets to find the most reliable markers
            for tri = 1:num_triplets
                triplet = triplets(tri, :);
                
                % skip triplet if any of the triplet markers are NaN
                if any(isnan(Q_f(1, :, triplet)), 'all')
                    continue;
                end
                
                % kabsch on the triplet
                Q_triplet = Q_f(1, :, triplet);
                P_triplet = P_calibrated(1, :, triplet);
                [R, t] = apply_kabsch(P_triplet, Q_triplet);
                
                % project all markers using this triplet's transformation
                P_prediction = transform_system(P_calibrated, R, t, true);
                
                % calculate true 3D Euclidean error for all markers
                errors = squeeze(vecnorm(Q_f - P_prediction, 2, 2))';
                
                % identify inliers based on the true 3D tolerance
                good_mask = errors < tolerance;
                good_mask(isnan(errors)) = false;
                
                good_count = sum(good_mask);
                error_sum  = sum(errors(good_mask));
                
                % keep triplet if it has more good markers, or same amount but better fit
                if good_count > best_good_count || (good_count == best_good_count && error_sum < best_error_sum)
                    best_good_count = good_count;
                    best_good_mask  = good_mask;
                    best_error_sum  = error_sum;
                end
            end
            
            % set bad markers to NaN only if at least one triplet was evaluated
            if best_good_count >= 0
                excluded = ~best_good_mask;         % exclude worst markers
                Q_trajectory(f, :, excluded) = NaN; % set bad markers to NaN
            end
        end

        % write clean trajectories back to trial
        for m = 1:numel(frame_markers)
            s_data.trials(tr).markers.(frame_markers(m)) = Q_trajectory(:, :, m);
        end
    end
end


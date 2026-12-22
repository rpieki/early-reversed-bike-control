function s_data = reconstruct_handlebar(s_data, calibrations, master_model, frame_markers)
    % Fills NaN and replace outliers for handlebar markers (HL, HR) using 1-DoF reconstruction.

    num_trials = numel(s_data.trials);
    for tr = 1:num_trials
        trial = s_data.trials(tr);
        calibration = calibrations(tr);

        bike_type     = calibration.bike_type;
        model         = master_model.(bike_type);
        steering_axis = model.steering_axis(:)';
        hm_offset     = model.hm_offset(:)';
        HL_model      = squeeze(model.handlebar(:,:,1));
        HR_model      = squeeze(model.handlebar(:,:,2));

        P_frame    = calibration.frame;
        Q_frame    = get_markers(trial, frame_markers, 1:3); 
        num_frames = size(Q_frame, 1);

        % get handlebar markers
        HL_lab = get_markers(trial, "HL", 1:3);
        HR_lab = get_markers(trial, "HR", 1:3);
        
        for f = 1:num_frames
            HL_f = HL_lab(f, :);
            HR_f = HR_lab(f, :);

            % check if HL and HR are nan
            HL_nan = any(isnan(HL_f));
            HR_nan = any(isnan(HR_f));
            
            % cannot reconstruct if both are nan or dont need too if both are good
            if (HL_nan && HR_nan) || (~HL_nan && ~HR_nan)
                continue;
            end

            % transform into local bike coordinate system
            Q_f = Q_frame(f,:,:);
            valid_markers = ~any(isnan(squeeze(Q_f)), 1);
            % cannot reconstruct if kabsch does not work
            if sum(valid_markers) < 3
                continue;
            end
            [R, t] = apply_kabsch(P_frame(:,:,valid_markers), Q_f(:,:,valid_markers));

            % use one handlebar marker o get steering angle and opposite marker
            if HR_nan
                p_lab   = HL_f;     % current position of the handlebar
                p_model = HL_model; % zero position of the master model
                p_missing_model = HR_model;
            else
                p_lab   = HR_f;
                p_model = HR_model; 
                p_missing_model = HL_model;
            end

            % transform to local bike coordinate system
            p_local = transform_system(p_lab, R, t);

            % let vectors start from the rotation center
            p_model_center = p_model - hm_offset;
            p_local_center = p_local - hm_offset;

            % project vector onto steering plane
            p_model_steering = p_model_center - dot(p_model_center, steering_axis) * steering_axis;
            p_local_steering = p_local_center - dot(p_local_center, steering_axis) * steering_axis;

            % avoid division by zero (when HL or HR is generally wrong and too close to steering axis)
            if norm(p_model_steering) < 1e-6 || norm(p_local_steering) < 1e-6
                continue;
            end

            % solve for steering angle
            cross_prod = cross(p_model_steering, p_local_steering);
            sin_theta  = dot(cross_prod, steering_axis);
            cos_theta  = dot(p_model_steering, p_local_steering);
            angle      = atan2(sin_theta, cos_theta);

            % rotate missing marker around steering axis by steering angle (Rodrigues)
            p_center         = p_missing_model - hm_offset;
            % Rodriguez formula
            p_rotated        = p_center * cos(angle) ...
                             + cross(steering_axis, p_center) * sin(angle) ...
                             + steering_axis * dot(steering_axis, p_center) * (1 - cos(angle));
            p_rotated_center = p_rotated + hm_offset;

            % transform back to lab
            p_lab = transform_system(p_rotated_center, R, t, true);

            % fill NaN or replace outlier frame (to be used for the next frame)
            if HR_nan
                HR_lab(f, :) = p_lab;
            else
                HL_lab(f, :) = p_lab;
            end
        end

        % write clean trajectories back to trial
        s_data.trials(tr).markers.HL = HL_lab;
        s_data.trials(tr).markers.HR = HR_lab;
    end
end
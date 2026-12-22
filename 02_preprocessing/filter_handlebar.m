function s_data = filter_handlebar(s_data, calibrations, master_model, frame_markers, tolerance, angle_tolerance, radius_axial_tolerance)
    % Identifies outliers of handlebar markers (HL, HR).
    %   tolerance, mm, threshold for HL-HR distance for frame being an outlier
    %   angle_tolerance, deg, threshold for the difference in HL and HR steering angle 
    %   radius_axial_tolerance, mm, threshold for the radius and axial difference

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
        HLHR_distance = calibration.HLHR_distance;
        HL_radius     = calibration.HL_radius;
        HR_radius     = calibration.HR_radius;
        HL_axial      = calibration.HL_axial;
        HR_axial      = calibration.HR_axial;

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

            % cannot reconstruct if both are nan
            if HL_nan && HR_nan
                continue;
            end

            % transform into local bike coordinate system
            Q_f = Q_frame(f,:,:);
            valid_markers = ~any(isnan(squeeze(Q_f)), 1);
            % cannot reconstruct if kabsch does not work
            if sum(valid_markers) < 3
                HL_lab(f, :) = NaN;
                HR_lab(f, :) = NaN;
                continue;
            end
            [R, t] = apply_kabsch(P_frame(:,:,valid_markers), Q_f(:,:,valid_markers));

            HL_local = transform_system(HL_f, R, t);
            HR_local = transform_system(HR_f, R, t);
            
            % swap check based on lateral position in local frame
            if ~HL_nan && HL_local(1) > 0 && ~HR_nan && HR_local(1) < 0
                % both swapped —> swap them back 
                % if this swap is wrongly applied it will be fixed in the rest of the code
                tmp = HL_lab(f, :);
                HL_lab(f, :) = HR_lab(f, :);
                HR_lab(f, :) = tmp;
            elseif ~HL_nan && HL_local(1) > 0
                % only HL on wrong side
                HL_lab(f, :) = NaN;
                HL_nan = true;
            elseif ~HR_nan && HR_local(1) < 0
                % only HR on wrong side
                HR_lab(f, :) = NaN;
                HR_nan = true;
            end

            % repeat because swap might changed coordinates
            HL_f = HL_lab(f, :);
            HR_f = HR_lab(f, :);
            HL_local = transform_system(HL_f, R, t);
            HR_local = transform_system(HR_f, R, t);

            % current HL angle and radius
            HL_center       = HL_local - hm_offset;
            HL_vertical     = HL_center - dot(HL_center, steering_axis) * steering_axis;
            HL_radius_f     = norm(HL_vertical);
            HL_model_center = HL_model - hm_offset;
            HL_model_perp   = HL_model_center - dot(HL_model_center, steering_axis) * steering_axis;
            HL_angle_rad    = atan2(dot(cross(HL_model_perp, HL_vertical), steering_axis), dot(HL_model_perp, HL_vertical));
            HL_angle        = rad2deg(HL_angle_rad);
            HL_axial_f      = dot(HL_center, steering_axis);
            
            % current HR angle and radius
            HR_center       = HR_local - hm_offset;
            HR_vertical     = HR_center - dot(HR_center, steering_axis) * steering_axis;
            HR_radius_f     = norm(HR_vertical);
            HR_model_center = HR_model - hm_offset;
            HR_model_perp   = HR_model_center - dot(HR_model_center, steering_axis) * steering_axis;
            HR_angle_rad    = atan2(dot(cross(HR_model_perp, HR_vertical), steering_axis), dot(HR_model_perp, HR_vertical));
            HR_angle        = rad2deg(HR_angle_rad);
            HR_axial_f      = dot(HR_center, steering_axis);

            HLHR_distance_f  = abs(norm(HL_f - HR_f) - HLHR_distance);
            diff_angle       = abs(HL_angle - HR_angle);
            diff_HL_radius   = abs(HL_radius_f - HL_radius);
            diff_HR_radius   = abs(HR_radius_f - HR_radius);
            diff_HL_axial    = abs(HL_axial_f - HL_axial);
            diff_HR_axial    = abs(HR_axial_f - HR_axial);
            % outlier check: both markers are present (outlier check)
            if ~HL_nan && ~HR_nan
                % both markers are present, inter-distance over threshold (something is wrong)
                if  (HLHR_distance_f > tolerance) || ... 
                    (diff_angle > angle_tolerance) || ...
                    (diff_HL_radius > radius_axial_tolerance && diff_HR_radius > radius_axial_tolerance)
                    
                    if (diff_HL_radius > radius_axial_tolerance || diff_HL_axial > radius_axial_tolerance) && ...
                       (diff_HR_radius > radius_axial_tolerance || diff_HR_axial > radius_axial_tolerance)
                        HL_nan = true;
                        HR_nan = true;
                    elseif (diff_HL_radius > radius_axial_tolerance || diff_HL_axial > radius_axial_tolerance)
                        HL_nan = true;
                    elseif (diff_HR_radius > radius_axial_tolerance || diff_HR_axial > radius_axial_tolerance)
                        HR_nan = true;
                    else
                        HL_nan = true;
                        HR_nan = true;
                    end
                else
                    % inter-distance within thresholds
                    continue;
                end
            elseif ~HL_nan && HR_nan
                % only HL present
                if diff_HL_radius > radius_axial_tolerance || diff_HL_axial > radius_axial_tolerance
                    HL_nan = true;
                end
            elseif ~HR_nan && HL_nan
                % only HR present
                if diff_HR_radius > radius_axial_tolerance || diff_HR_axial > radius_axial_tolerance
                    HR_nan = true;
                end
            end

            % check if states have changed
            if HL_nan
                HL_lab(f, :) = NaN;
            end
            
            if HR_nan
                HR_lab(f, :) = NaN;
            end
        end

        % write clean trajectories back to trial
        s_data.trials(tr).markers.HL = HL_lab;
        s_data.trials(tr).markers.HR = HR_lab;
        % save tolerance
        s_data.trials(tr).metadata.tolerance_handlebars = tolerance;
    end
end
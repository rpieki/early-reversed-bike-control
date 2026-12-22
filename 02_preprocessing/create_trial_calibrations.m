function calibrations = create_trial_calibrations(s_data, frame_markers, handlebar_markers, models) % fs handlebar_marker
    % Create a calibration for every trial.

    velocity3D_threshold = 25; %mm/s
    distance_tolerance = 3; %mm/s
    min_num_frames = 25;
    max_num_frames = 250;

    assert(all(isequal(frame_markers, models.NB.frame_markers)), '  frame_markers do not match master model.');
    assert(all(ismember(handlebar_markers, models.NB.handlebar_markers)), '  handlebar_markers do not match master model.');
    % only HL and HR is necessary for the calibrations, Front is ignored only important for master calibration 

    num_fmarker = numel(frame_markers);
    num_trials = numel(s_data.trials);
    calibrations = repmat(struct('frame_valid', false, 'handlebar_valid', false), num_trials, 1);
    
    for tr = 1:num_trials
        trial = s_data.trials(tr);
        bike_type = trial.metadata.bike;
        master_model = models.(bike_type);
        calibrations(tr).bike_type = bike_type;

        % get the frame calibration
        frame_array = get_markers(trial, frame_markers, 1:3);
        num_frames = size(frame_array, 1);
    
        % get all low velocity frames
        velocity3D = calculate_velocity(trial, 1:3);
        valid_velocities = velocity3D < velocity3D_threshold;
    
        % get all pairwise combinations
        pairs = nchoosek(1:num_fmarker, 2);
        num_pairs = size(pairs, 1);
        distances = zeros(num_frames, num_pairs);

        % compute pairwise distances per frame
        for p = 1:num_pairs
            m1 = frame_array(:, :, pairs(p,1));
            m2 = frame_array(:, :, pairs(p,2));
            distances(:, p) = vecnorm(m1 - m2, 2, 2);
        end
    
        % compute median per inter-marker distance
        medians = median(distances, 1, 'omitnan');
    
        % create mask
        pair_mask = abs(distances - medians) < distance_tolerance;

        % condense mask
        valid_distances = all(pair_mask, 2);
        
        % unite mask with velocity mask
        valid_mask = valid_distances & valid_velocities;

        valid_count =  sum(valid_mask);

        if valid_count < min_num_frames
            % not enough frames
            continue;
        end

        valid_frame = frame_array(valid_mask, :, :);

        % remove too many frames
        if valid_count > max_num_frames
            idx = round(linspace(1, valid_count, max_num_frames));
            valid_frame = valid_frame(idx, :, :);
        end
        
        % create the calibration
        Q_ref = valid_frame(1, :, :);
        Q = valid_frame(2:end, :, :);

        % use kabsch between reference frame and other valid frames
        [R, t] = apply_kabsch(Q_ref, Q);
        % transform other valid frames to reference frame
        Q_aligned = [Q_ref; transform_system(Q, R, t)];

        % take mean over all transformed valid frames
        Q_super = mean(Q_aligned, 1);

        % transform into local system via master model (to respect master axis)
        P_master = master_model.frame; % make sure to have the same frame markers for master and trial calibration
        [R, t] = apply_kabsch(P_master, Q_super);
        P_local = transform_system(Q_super, R, t);

        % save calibration
        calibrations(tr).frame_valid     = true;
        calibrations(tr).frame = P_local;

        % create the handlebar calibration
        % update HLHR_distance
        handlebar_array = get_markers(trial, handlebar_markers, 1:3);

        HL_all = squeeze(handlebar_array(:, :, 1));
        HR_all = squeeze(handlebar_array(:, :, 2));

        % create velocity mask
        valid_handlebar_velocities = max(calculate_velocity(trial, 1:3, "HL"), calculate_velocity(trial, 1:3, "HR")) < velocity3D_threshold;

        % calculate raw distance for all frames
        all_hlhr_distances = vecnorm(HL_all - HR_all, 2, 2);

        % find the median for the handlebars
        hlhr_median = median(all_hlhr_distances, 'omitnan');

        % create valid mask for the handlebars
        handlebar_mask = abs(all_hlhr_distances - hlhr_median) < distance_tolerance;
        handlebar_mask = valid_handlebar_velocities & handlebar_mask;

        % not enough frames for handlebar calibration
        if sum(handlebar_mask) < min_num_frames
            continue;
        end

        % apply handlebar mask
        valid_handlebar = handlebar_array(handlebar_mask, :, :);

        HL = squeeze(valid_handlebar(:, :, 1));
        HR = squeeze(valid_handlebar(:, :, 2));

        % median distance over valid frames
        HLHR_distance = median(vecnorm(HL - HR, 2, 2), 'omitnan');

        % compute HL and HR radii in local frame
        steering_axis = master_model.steering_axis';
        hm_offset     = master_model.hm_offset;

        Q_frame_hb = frame_array(handlebar_mask, :, :);
        [R_hb, t_hb] = apply_kabsch(P_master, Q_frame_hb);
        
        HL_local = transform_system(valid_handlebar(:,:,1), R_hb, t_hb);
        HR_local = transform_system(valid_handlebar(:,:,2), R_hb, t_hb);
        
        HL_center = HL_local - hm_offset;
        HR_center = HR_local - hm_offset;
        HL_vert   = HL_center - (HL_center * steering_axis') .* steering_axis;
        HR_vert   = HR_center - (HR_center * steering_axis') .* steering_axis;
        
        HL_radius = median(vecnorm(HL_vert, 2, 2), 'omitnan');
        HR_radius = median(vecnorm(HR_vert, 2, 2), 'omitnan');

        % compute axial reference
        HL_axial = HL_center * steering_axis';
        HR_axial = HR_center * steering_axis';
        
        HL_axial_ref = median(HL_axial, 'omitnan');
        HR_axial_ref = median(HR_axial, 'omitnan');

        % save calibration
        calibrations(tr).handlebar_valid = true;
        calibrations(tr).HLHR_distance = HLHR_distance;
        calibrations(tr).HL_radius     = HL_radius;
        calibrations(tr).HR_radius     = HR_radius;
        calibrations(tr).HL_axial      = HL_axial_ref;
        calibrations(tr).HR_axial      = HR_axial_ref;
    end

    % solve uncalibrated frame trials
    invalid_mask = ~[calibrations.frame_valid];
    for tr = 1:num_trials
        if ~invalid_mask(tr)
            % skip calibrated trials
            continue
        end

        bike_type = calibrations(tr).bike_type;
        % find nearest calibrated trial to use for an uncalibrated trial
        replace_mask  = [calibrations.frame_valid] & strcmp({calibrations.bike_type}, bike_type);
        replace_idxs  = find(replace_mask);
        [~, nearest_idx] = min(abs(replace_idxs - tr));
        replace_idx = replace_idxs(nearest_idx);
        
        calibrations(tr).frame = calibrations(replace_idx).frame;
    end

    % solve uncalibrated handlebar trials
    invalid_mask = ~[calibrations.handlebar_valid];
    for tr = 1:num_trials
        if ~invalid_mask(tr)
            % skip calibrated trials
            continue
        end

        bike_type = calibrations(tr).bike_type;
        % find nearest calibrated trial to use for an uncalibrated trial
        replace_mask  = [calibrations.handlebar_valid] & strcmp({calibrations.bike_type}, bike_type);
        replace_idxs  = find(replace_mask);
        [~, nearest_idx] = min(abs(replace_idxs - tr));
        replace_idx = replace_idxs(nearest_idx);
        
        calibrations(tr).HLHR_distance = calibrations(replace_idx).HLHR_distance;
        calibrations(tr).HL_radius     = calibrations(replace_idx).HL_radius;
        calibrations(tr).HR_radius     = calibrations(replace_idx).HR_radius;
        calibrations(tr).HL_axial      = calibrations(replace_idx).HL_axial;
        calibrations(tr).HR_axial      = calibrations(replace_idx).HR_axial;
    end
end


function deviation = calculate_deviation(trial, model, calibration, absolute)
    % Computes the lean-free lateral deviation of the bike's path from its starting position, per frame. 
    % Tracks a point on the roll axis (which does not move due to lean only actual translation.

    Q_lab  = get_markers(trial, model.frame_markers, 1:3);
    [R, t] = apply_kabsch(calibration.frame, Q_lab);   % R: [3x3xf], t: [fx3]

    num_frames  = size(R, 3);
    point_local = repmat(reshape(model.roll_axis_point, 1, 3, 1), num_frames, 1, 1);

    point_lab = transform_system(point_local, R, t, true); % local -> lab
    point_lab = squeeze(point_lab); % [f x 3]

    lateral   = point_lab(:, 1) / 1000; % mm -> m
    deviation = lateral - lateral(1);
    if absolute
        deviation = abs(deviation);
    end
end
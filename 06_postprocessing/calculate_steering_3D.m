function steering_angles = calculate_steering_3D(trial, model, calibration)
    % Calculates the 3D steering angle series using per-frame Kabsch.
    % Eliminates roll-induced crosstalk by transforming HL and HR into the instantaneous local frame at each timestep.
    % Measures rotation around the true steering axis defined in the static calibration trials.

    marker_data = trial.markers;

    hl   = get_marker(marker_data, "HL", ':');
    hr   = get_marker(marker_data, "HR", ':');
    model_hl = squeeze(model.handlebar(:,:,1));
    model_hr = squeeze(model.handlebar(:,:,2));

    % get per-frame rotation matrices
    Q_lab        = get_markers(trial, model.frame_markers, 1:3);
    [R_frame, ~] = apply_kabsch(calibration.frame, Q_lab);

    % steering axis in local frame
    steering_axis = model.steering_axis(:)';

    % reference handlebar direction from calibration, projected onto
    % the plane perpendicular to the steering axis
    handlebar_ref      = model_hr - model_hl;
    handlebar_ref_perp = handlebar_ref - dot(handlebar_ref, steering_axis) * steering_axis;
    handlebar_ref_perp = handlebar_ref_perp / norm(handlebar_ref_perp);

    % orthonormal basis in the steering plane
    u = handlebar_ref_perp;
    v = cross(steering_axis, u);

    num_frames = size(hl, 1);
    steering_angles = zeros(num_frames, 1);

    for i = 1:num_frames
        R = R_frame(:, :, i);

        % transform into instantaneous local frame
        handlebar_lab   = hr(i, :) - hl(i, :);
        handlebar_local = handlebar_lab * R;

        % project onto plane perpendicular to steering axis
        handlebar_perp = handlebar_local - dot(handlebar_local, steering_axis) * steering_axis;

        % signed angle from reference to current, around steering axis
        steering_angles(i) = atan2d(dot(handlebar_perp, v), dot(handlebar_perp, u));
    end
    steering_angles = -steering_angles; % fix the convention for the roll angle
end
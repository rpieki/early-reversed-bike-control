function roll_angles = calculate_roll_3D(trial, model, calibration)
    % Calculates the roll angle series using per-frame Kabsch.
    % Projects lab gravity into the instantaneous local frame and measures the lateral tilt around the true roll axis
    % defined in the static calibration trials.

    Q_lab         = get_markers(trial, model.frame_markers, 1:3);
    [R_frames, ~] = apply_kabsch(calibration.frame, Q_lab);

    num_frames = size(R_frames, 3);
    roll_angles = zeros(num_frames, 1);

    % roll axis in local frame
    roll_axis = model.roll_axis(:)';

    % reference gravity direction, projected onto the plane
    % perpendicular to the roll axis (upright bike = reference)
    gravity_lab      = model.gravity;
    gravity_ref_perp = gravity_lab - dot(gravity_lab, roll_axis) * roll_axis;
    gravity_ref_perp = gravity_ref_perp / norm(gravity_ref_perp);

    % orthonormal basis in the roll plane
    u = gravity_ref_perp;
    v = cross(roll_axis, u);

    for i = 1:num_frames
        R = R_frames(:, :, i);

        % gravity in local frame
        gravity_local = gravity_lab * R;

        % project onto plane perpendicular to roll axis
        gravity_perp = gravity_local - dot(gravity_local, roll_axis) * roll_axis;

        % signed angle from reference (upright) to current, around roll axis
        roll_angles(i) = - atan2d(dot(gravity_perp, v), dot(gravity_perp, u));
    end
end
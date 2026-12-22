function steering_angles = calculate_steering(trial)
    % Calculates the steering angle series for a trial as the angle between handlebar and frame in the horizontal x-y plane.
    % This simpler 2D method is an alternative to the 3D calculation and can be used as a check for it.

    marker_data = trial.markers;

    % get necessary forward and lateral coordinates for markers
    hm = get_marker(marker_data, "HM", 1:2);
    back  = get_marker(marker_data, "Back", 1:2);
    hl    = get_marker(marker_data, "HL", 1:2);
    hr    = get_marker(marker_data, "HR", 1:2);

    % construct vectors
    forward    = hm - back;
    handlebars = hr - hl;
    % calculate the pointing direction in radians
    angle_frame = atan2(forward(:, 2), forward(:, 1));
    angle_bars  = atan2(handlebars(:, 2), handlebars(:, 1));

    % find the difference between them, subtract pi/2 bc handlebars is perpendicular to the frame
    steering_raw = angle_bars - angle_frame + (pi/2);
    % angle should stay between -180 and +180 Degrees
    angles_rad = wrapToPi(steering_raw);
    steering_angles = rad2deg(angles_rad); % convert to degrees
    steering_angles = -steering_angles; % fix the convention for the roll angle
end


function local_trajectory = get_local_trajectory(steering_trial, model, source_markers, target_markers)
    % Transforms target markers into frame-corrected local coordinates using per-frame Kabsch to remove bike motion.

    % master bike local coord system
    P_local = model.frame;
    % frame frames lab coord system
    Q_lab = get_markers(steering_trial, source_markers);
    % target frames lab coord system
    X_target = get_markers(steering_trial, target_markers);

    % per-frame Kabsch to remove bike motion
    [R, t] = apply_kabsch(P_local, Q_lab);

    local_trajectory = transform_system(X_target, R, t); % [f x 3 x m]
end

function jump_results = detect_jumps(s_data, threshold_mm, target_markers)
    % Detects physically impossible marker jumps per trial per marker.
    % Ignores frame-to-frame transitions that cross a NaN section.

    jump_results = struct();
    num_trials   = numel(s_data.trials);

    for t = 1:num_trials
        trial      = s_data.trials(t);
        trial_name = trial.trial_name;
        markers    = fieldnames(trial.markers);

        jump_results(t).trial_name = trial_name;
        jump_results(t).markers    = struct();

        for m = 1:numel(markers)
            name = markers{m};

            if ~isempty(target_markers) && ~ismember(name, target_markers)
                continue;
            end

            trajectory  = trial.markers.(name);
            num_frames  = size(trajectory, 1);
            jump_frames = [];
            jump_values = [];

            for f = 2:num_frames
                point1 = trajectory(f-1,:);
                point2 = trajectory(f,:);

                if any(isnan(point1)) || any(isnan(point2))
                    continue;
                end

                distance = norm(point2 - point1);
                if distance > threshold_mm
                    jump_frames(end+1) = f;
                    jump_values(end+1) = distance;
                end
            end

            jump_results(t).markers.(name).num_jumps   = numel(jump_frames);
            jump_results(t).markers.(name).jump_frames = jump_frames;
            jump_results(t).markers.(name).jump_values = jump_values;
        end
    end
end
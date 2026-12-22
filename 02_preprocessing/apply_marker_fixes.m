function s_data = apply_marker_fixes(s_data, marker_fixes)
    % Applies manual marker fixes defined in marker_fixes.csv.
    % Supported fix types:
    %   swap: swaps marker with replacement in interval (one row swaps both)
    %   set_nan: sets marker to NaN in interval

    % get all trial names once
    trial_names = string({s_data.trials.trial_name});
    trial_ids   = string(marker_fixes.trial_id);

    for row = 1:height(marker_fixes)
        trial_id  = trial_ids(row);
        t         = find(trial_names == trial_id, 1);

        if isempty(t)
            continue;
        end

        marker    = char(marker_fixes.marker(row));
        fix_type  = char(marker_fixes.fix_type(row));
        start_f   = marker_fixes.start_frame(row);
        num_frames = size(s_data.trials(t).markers.(marker), 1);

        end_frame = string(marker_fixes.end_frame(row));
        if end_frame == "end"
            end_frame = num_frames;
        else
            end_frame = str2double(end_frame);
        end

        frames = max(1, start_f) : min(num_frames, end_frame);

        switch fix_type
            case 'swap'
                replacement = char(marker_fixes.replacement(row));
                % store both before swapping
                original_marker      = s_data.trials(t).markers.(marker)(frames,:);
                original_replacement = s_data.trials(t).markers.(replacement)(frames,:);
                % swap both directions in one operation
                s_data.trials(t).markers.(marker)(frames,:)      = original_replacement;
                s_data.trials(t).markers.(replacement)(frames,:) = original_marker;
                fprintf('  Fixed Marker %s and %s in %s\n', marker, replacement, trial_id);
                
            case 'set_nan'
                s_data.trials(t).markers.(marker)(frames,:) = NaN;
                fprintf('  Fixed Marker %s in %s\n', marker, trial_id);
        end
    end
end
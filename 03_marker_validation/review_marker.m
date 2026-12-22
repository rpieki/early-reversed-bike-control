function [action, working_trajectory, is_done, cut_frame] = review_marker(h_fig, trial_raw, trial_processed, ...
        marker, problem, settings)
    % Reviews a single marker problem interactively.

    raw_trajectory      = trial_raw.markers.(marker);
    original_processed  = trial_processed.markers.(marker);
    working_trajectory  = original_processed;

    nan_count   = problem.nan_count;
    num_jumps   = problem.num_jumps;
    num_devs    = problem.num_devs;
    nan_frames  = problem.nan_frames;
    jump_frames = problem.jump_frames;
    dev_frames  = problem.dev_frames;
    jump_values = problem.jump_values;
    dev_values  = problem.dev_values;
    cut_frame   = problem.cut_frame;

    action    = 'skip';
    is_done   = false;

    % initial plot
    plot_marker_validation(h_fig, raw_trajectory, working_trajectory, marker, ...
        trial_processed.trial_name, nan_count, num_jumps, num_devs, cut_frame);

    while true
        waitforbuttonpress;
        key_stroke = get(h_fig, 'CurrentKey');

        replot = false;

        switch key_stroke
            case 'escape'
                % exit
                action  = 'skip';
                is_done = true;
                return;

            case 'return'
                % confirm trajectory
                if isnan(cut_frame)
                    current_nan = compute_nan(working_trajectory);
                else
                    current_nan = compute_nan(working_trajectory(1:cut_frame, :));
                end
                if current_nan > 0
                    sgtitle(h_fig, 'CANNOT ACCEPT: NaN still present. Use [i] interpolate or [e] fill ends first.', ...
                        'Color', 'r', 'FontSize', 12, 'FontWeight', 'bold');
                    drawnow;
                    pause(1.5);
                    plot_marker_validation(h_fig, raw_trajectory, working_trajectory, marker, ...
                        trial_processed.trial_name, current_nan, ...
                        compute_jumps(working_trajectory, settings.jump_threshold_mm), ...
                        compute_deviation(raw_trajectory, working_trajectory, settings.deviation_threshold_mm), ...
                        cut_frame);
                else
                    action = 'accept';
                    break;
                end

            case 'w'
                % use raw trajectory
                n = size(original_processed, 1);
                working_trajectory = raw_trajectory(1:n, :);
                replot = true;

                working_trajectory = remove_local_jitter(working_trajectory, settings.sg_window_frames);
                
            case 'i'
                % interpolate trajectory
                nan_mask = any(isnan(working_trajectory), 2);

                working_trajectory = fillmissing(working_trajectory, 'linear', ...
                    'SamplePoints', 1:size(working_trajectory,1), ...
                    'EndValues', NaN);
                replot = true;

                if any(nan_mask)
                    smoothed = remove_local_jitter(working_trajectory, settings.sg_window_frames);
                    
                    % only overwrite missing frames from before
                    working_trajectory(nan_mask, :) = smoothed(nan_mask, :);
                end

            case 'e'
                % fill trajectory ends with same end values
                nan_mask = any(isnan(working_trajectory), 2);

                working_trajectory = fillmissing(working_trajectory, 'linear', ...
                    'EndValues', 'nearest', ...
                    'SamplePoints', 1:size(working_trajectory,1));
                replot = true;

                if any(nan_mask)
                    smoothed = remove_local_jitter(working_trajectory, settings.sg_window_frames);
                    
                    working_trajectory(nan_mask, :) = smoothed(nan_mask, :);
                end

            case 'r'
                % use reconstructed trajectory
                working_trajectory = original_processed;
                replot = true;

            case 'x'
                % unconfirm trajectory
                action = 'invalid';
                break;

            case 'space'
                % skip problem
                action = 'skip';
                break;

            case 'h'
                % get info about the problems in the trajectory
                fprintf(' --- Problem Info ---\n');
                fprintf('  NaN (%d frames):\n', nan_count);
                for i = 1:numel(nan_frames); fprintf('    frame %d\n', nan_frames(i)); end

                fprintf('  Jumps (%d):\n', num_jumps);
                for i = 1:numel(jump_frames); fprintf('    frame %d: %.0fmm\n', jump_frames(i), jump_values(i)); end

                fprintf('  Deviations (%d frames):\n', num_devs);
                for i = 1:numel(dev_frames); fprintf('    frame %d: %.0fmm\n', dev_frames(i), dev_values(i)); end
                fprintf('---------------------\n');

            case 'n'
                % fill certain frame range with NaN
                answer = inputdlg('Enter frame range (e.g. 400:450 or 412):', 'Set NaN', 1);
                if ~isempty(answer)
                    try
                        f = eval(answer{1});
                        working_trajectory(f, :) = NaN;
                        replot = true;
                    catch
                        fprintf('  Invalid frame range.\n');
                    end
                end
            case 'f'
                % fill NaNs with raw trajectory
                nan_mask = any(isnan(working_trajectory), 2);
                raw_valid = ~any(isnan(raw_trajectory), 2);
                
                % fill NaN frames from raw where raw is valid
                fill_mask = nan_mask & raw_valid;
                working_trajectory(fill_mask, :) = raw_trajectory(fill_mask, :);
                
                % apply SG filter only on filled segments
                working_trajectory = remove_local_jitter(working_trajectory, settings.sg_window_frames);
                replot = true;  
            case 'o'
                % activate data cursor mode to select data points to find out frame
                datacursormode(h_fig, 'on');
            case 'p'
                % disable data cursor mode (by replotting same trajectory)
                replot = true;
            case 'c'
                answer = inputdlg('Enter frame to trim from:', 'Cut', 1);
                if ~isempty(answer)
                    try
                        f = eval(answer{1});
                        cut_frame = f;
                        replot = true;
                    catch
                        fprintf('  Invalid frame.\n');
                    end
                end
        end

        if replot
            current_nan   = compute_nan(working_trajectory);
            current_jumps = compute_jumps(working_trajectory, settings.jump_threshold_mm);
            current_devs  = compute_deviation(raw_trajectory, working_trajectory, settings.deviation_threshold_mm);
            % keep original jump_frames and dev_frames as reference markers
            plot_marker_validation(h_fig, raw_trajectory, working_trajectory, marker, ...
                trial_processed.trial_name, current_nan, current_jumps, current_devs, cut_frame);
        end
    end

    fprintf('  %s | %s -> %s\n', trial_processed.trial_name, marker, action);
end


function n = compute_nan(trajectory)
    n = sum(any(isnan(trajectory), 2));
end


function n = compute_jumps(trajectory, threshold_mm)
    n = 0;
    for f = 2:size(trajectory,1)
        point1 = trajectory(f-1,:);
        point2 = trajectory(f,:);
        if any(isnan(point1)) || any(isnan(point2)); continue; end
        if norm(point2 - point1) > threshold_mm
            n = n + 1;
        end
    end
end


function n = compute_deviation(raw, working, threshold_mm)
    n_frames   = min(size(raw,1), size(working,1));
    both_valid = ~any(isnan(raw(1:n_frames,:)), 2) & ...
                 ~any(isnan(working(1:n_frames,:)), 2);
    diff_vals  = working(both_valid,:) - raw(both_valid,:);
    distances  = sqrt(sum(diff_vals .^ 2, 2));
    n          = sum(distances > threshold_mm);
end

function x = remove_local_jitter(x, sg_window)
    % finds NaN-free segments to apply savitzky-golay filter
    
    valid_mask = ~isnan(x(:, 1));
    edges = diff([0; valid_mask; 0]);
    start_idxs = find(edges == 1);
    end_idxs   = find(edges == -1) - 1;
    
    for i = 1:numel(start_idxs)
        segment_len = end_idxs(i) - start_idxs(i) + 1;
        if segment_len >= sg_window
            segment = x(start_idxs(i) : end_idxs(i), :);
            x(start_idxs(i) : end_idxs(i), :) = sgolayfilt(segment, 2, sg_window);
        end
    end
end
function problems = collect_problems(data_processed, data_raw, fixes, all_markers, jump_threshold, deviation_threshold)
    % Collects all problem marker-trial combinations not yet reviewed.
    % A problem is defined as any marker with NaN frames, trajectory jumps or deviations from raw.
    % Already reviewed markers (present in fixes) are skipped.

    problems = struct('subject_idx', {}, 'trial_idx', {}, 'marker', {}, ...
        'nan_count', {}, 'nan_frames', {}, ...
        'num_jumps', {}, 'jump_frames', {}, 'jump_values', {}, ...
        'num_devs', {}, 'dev_frames', {}, 'dev_values', {}, ...
        'cut_frame', {});

    for s = 1:numel(data_processed)
        % detect problems per subject
        nan_results = count_nan(data_processed(s), all_markers);
        jmp_results = detect_jumps(data_processed(s), jump_threshold, all_markers);
        dev_results = detect_deviation(data_raw(s), data_processed(s), deviation_threshold, all_markers);

        for tr = 1:numel(data_processed(s).trials)
            trial_id = data_processed(s).trials(tr).trial_name;

            for m = 1:numel(all_markers)
                marker = all_markers(m);
                % skip if already reviewed (accept or invalid)
                match = strcmp(fixes.trial_id, trial_id) & strcmp(fixes.marker, marker);
                if any(match) && ismember(fixes.status(match), {'accept', 'invalid'})
                    continue;
                end

                % skip if marker not found
                if ~isfield(nan_results(tr).markers, marker); continue; end

                nan_count = nan_results(tr).markers.(marker).nan_count;
                num_jumps = jmp_results(tr).markers.(marker).num_jumps;
                num_devs  = dev_results(tr).markers.(marker).num_devs;

                % skip if no problems found
                if nan_count == 0 && num_jumps == 0 && num_devs == 0; continue; end

                % add to problem list
                idx = numel(problems) + 1;
                problems(idx).subject_idx = s;
                problems(idx).trial_idx   = tr;
                problems(idx).marker      = marker;
                % num
                problems(idx).nan_count   = nan_count;
                problems(idx).num_jumps   = num_jumps;
                problems(idx).num_devs    = num_devs;
                % frames
                problems(idx).jump_frames = jmp_results(tr).markers.(marker).jump_frames;
                problems(idx).dev_frames  = dev_results(tr).markers.(marker).dev_frames;
                problems(idx).nan_frames  = nan_results(tr).markers.(marker).nan_frames;
                % values
                problems(idx).jump_values = jmp_results(tr).markers.(marker).jump_values;
                problems(idx).dev_values  = dev_results(tr).markers.(marker).dev_values;
                % attach cut_frame from fixes
                if any(match) && ~isnan(fixes.cut_frame(match))
                    problems(idx).cut_frame = fixes.cut_frame(match);
                else
                    problems(idx).cut_frame = nan;
                end
            end
        end
    end
end
function s_data = remove_jitter(s_data, sg_window)
    % Applies a 2nd order Savitzky-Golay filter to remove marker jitter.
    %   window: odd integer, size of the filter window

    num_trials = numel(s_data.trials);

    for t = 1:num_trials
        markers = fieldnames(s_data.trials(t).markers);
        for m = 1:numel(markers)
            name = markers{m};

            x = s_data.trials(t).markers.(name);

            valid_mask = ~isnan(x(:, 1));
            edges = diff([0; valid_mask; 0]);
            start_idxs = find(edges == 1);
            end_idxs   = find(edges == -1) - 1;

            segment_lengths = end_idxs - start_idxs + 1;
            
            segments_mask = segment_lengths < sg_window;
            start_idxs(segments_mask) = [];
            end_idxs(segments_mask) = [];
            
            for i = 1:numel(start_idxs)
                segment = x(start_idxs(i) : end_idxs(i), :);
                filtered_segment = sgolayfilt(segment, 2, sg_window);
                x(start_idxs(i) : end_idxs(i), :) = filtered_segment;
            end

            s_data.trials(t).markers.(name) = x;
        end
    end
end
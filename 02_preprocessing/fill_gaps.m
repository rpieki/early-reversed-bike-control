function s_data = fill_gaps(s_data, fs, max_gap_ms, target_markers, fill_ends)
    % Fills gaps that are shorter than max_gap.
    %   target_markers: optional string array, if provided, only these markers are filled
    %   fill_ends: optional boolean, if true, leading/trailing NaNs are also filled

    if nargin < 4 || isempty(target_markers)
        target_markers = []; 
    end

    if nargin < 5 || isempty(fill_ends)
        fill_ends = false;
    end
    
    max_gap_frames = time2frames(max_gap_ms, fs);
    num_trials = numel(s_data.trials);

    for tr = 1:num_trials
        markers = fieldnames(s_data.trials(tr).markers);
        for m = 1:numel(markers)
            name = markers{m};
            
            if ~isempty(target_markers) && ~ismember(string(name), target_markers)
                continue
            end

            data_raw = s_data.trials(tr).markers.(name);
            
            if fill_ends
                s_data.trials(tr).markers.(name) = fillmissing(data_raw, 'linear', ...
                    'MaxGap', max_gap_frames, 'EndValues', 'nearest', ...
                    'SamplePoints', 1:size(data_raw, 1));
            else
                s_data.trials(tr).markers.(name) = fillmissing(data_raw, 'linear', ...
                    'MaxGap', max_gap_frames, 'EndValues', 'none', ...
                    'SamplePoints', 1:size(data_raw, 1));
            end
        end
    end
end
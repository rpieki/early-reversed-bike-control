function trials = get_subject(subject_path, relevant_markers)
    % Extracts all trials for one subject.
    % Every .c3d file is a trial containing markers and sampling frequencies.

    % get all .c3d files in subject folder
    c3d_files = dir(fullfile(subject_path, '*.c3d'));
    
    % define storage struct
    num_trials = numel(c3d_files);
    trial_structure = struct('trial_name', '', 'markers', [], 'sampling_frequency', 0);
    trials = repmat(trial_structure, num_trials, 1);

    % import all trials of a subject
    for t = 1:num_trials
        c3d_file = c3d_files(t);
        c3d_path = fullfile(c3d_file.folder, c3d_file.name);
        
        % name trial from filename
        [~, trial_name, ~] = fileparts(c3d_path);
        trials(t).trial_name = trial_name;
        
        % read c3d file
        trial = ezc3dRead(c3d_path);
        % get c3d file data
        trials(t).sampling_frequency = trial.parameters.POINT.RATE.DATA; % sampling rate
        marker_data  = trial.data.points;                                % marker time series
        marker_names = trial.parameters.POINT.LABELS.DATA;               % marker names
        trials(t).markers = format_markers(marker_data, marker_names, relevant_markers);
    end
end

%% Helper functions
function markers = format_markers(marker_data, marker_names, relevant_markers)
    % Formats markers to a struct with its name and transposed time series data.
    % relevant_markers: table with columns marker_name and type

    names = relevant_markers;

    % get indices of relevant markers present in the data
    [is_present, idxs] = ismember(names, marker_names);

    target_names = names(is_present);
    target_idxs = idxs(is_present);

    markers = struct();
    
    % re-format markers
    for m = 1:numel(target_idxs)
        name = target_names{m};
        idx  = target_idxs(m);

        % extract and transpose to time x dim
        data = squeeze(marker_data(:, idx, :))';

        % skip markers that are entirely NaN
        if ~all(isnan(data), 'all')
            markers.(name) = data;
        else
            fprintf('  WARNING: marker %s entirely NaN\n', name);
        end
    end
end


 % Script validates the pre-processing of the markers manually.
% To undo validation of an marker: Open fixes, delete the row and use following code to save changes:
%     filepath = fullfile(masterpath, 'fixes.mat'); save(filepath, 'fixes');
clear; close all; clc;
project_setup


%% Settings
protocol = "WI";

% problem thresholds
jump_threshold      = 30; % mm, identifies jumps in the markers themselves 
deviation_threshold = 20; % mm, difference between raw and reconstructed trajectory frame


%% Preparations
outpath    = fullfile("data", "out", protocol);
masterpath = fullfile("data", "master", protocol);
savepath   = fullfile(outpath, 'data_validated.mat');

% load data
load(fullfile(outpath, 'data_processed.mat'), 'data'); data_processed = data;
load(fullfile(outpath, 'data_raw.mat'), 'data'); data_raw = data;
clear data;

% load fixes
fixes = load_fixes(masterpath);
% load master bike models
load(fullfile("data", "out", "master_calibration", "master_models.mat"), 'models');
% load and save settings
settingspath = fullfile(masterpath, "settings.mat");
load(settingspath, 'settings');
settings.jump_threshold_mm      = jump_threshold;
settings.deviation_threshold_mm = deviation_threshold;
save(settingspath, 'settings');

% define marker groups
frame_markers     = ["HM", "Back", "BL", "BR", "Seat"];
handlebar_markers = ["HL", "HR"];
virtual_markers   = [];
check_markers     = [frame_markers, handlebar_markers];

fs = get_fs(data_processed);
num_subjects     = numel(data_processed);
all_calibrations = cell(num_subjects, 1);


%% Validate Markers
fprintf('--- Marker Validation starting ---\n');

% collects problems in trajectories but skips accept and invalid, shows changed
problems = collect_problems(data_processed, data_raw, fixes, check_markers, jump_threshold, deviation_threshold);

% print problem counts and create calibrations
counts = arrayfun(@(s) sum([problems.subject_idx] == s), 1:num_subjects);
for s = 1:num_subjects
    count = counts(s);
    fprintf('  %s: %d problems\n', data_processed(s).subject, counts(s));
    if count > 0
        all_calibrations{s} = create_trial_calibrations(data_processed(s), frame_markers, handlebar_markers, models);
    end
end

fprintf('  Total: %d problems\n', numel(problems));
 
% review loop
h_fig    = figure('Name', 'Marker Validation', 'Units', 'normalized', 'Position', [0 0.05 1 0.9]);
reviewed = 0;
p = 1;

while p <= numel(problems)
    problem         = problems(p);
    s               = problem.subject_idx;
    tr              = problem.trial_idx;
    marker          = problem.marker;
    trial_raw       = data_raw(s).trials(tr);
    trial_processed = data_processed(s).trials(tr);

    fprintf('  [%d/%d] %s | %s | NaN: %d | jumps: %d | deviations: %d\n', ...
        p, numel(problems), trial_processed.trial_name, marker, ...
        problem.nan_count, problem.num_jumps, problem.num_devs);
    
    % review marker problem with a interactive plot
    [action, working_trajectory, is_done, cut_frame] = review_marker( ...
        h_fig, trial_raw, trial_processed, marker, problem, settings);

    if ismember(action, {'accept', 'invalid'})
        old_trajectory = data_processed(s).trials(tr).markers.(marker);
        data_processed(s).trials(tr).markers.(marker) = working_trajectory;
        fixes    = update_fixes(fixes, trial_processed.trial_name, marker, action, working_trajectory, masterpath, cut_frame);
        reviewed = reviewed + 1;

        % if marker is a frame marker it changes the handlebar marker reconstruction
        if ~isequal(old_trajectory, working_trajectory)
            % trajectories are different

            % rerun handlebar pipeline for this trial
            % create temporary subject structure for the one current trial
            temp         = struct('trials', data_processed(s).trials(tr));
            calibration  = all_calibrations{s}(tr);
            temp         = filter_handlebar(temp, calibration, models, frame_markers, ...
                settings.tolerance_handlebars_mm, settings.tolerance_angle_deg, settings.tolerance_radius_axial_mm);
            temp         = fill_gaps(temp, fs, settings.interpolate_short_ms, handlebar_markers);
            temp         = reconstruct_handlebar(temp, calibration, models, frame_markers);

            % write reconstructed trajectory to original processed data
            if ismember(marker, frame_markers)
                data_processed(s).trials(tr).markers.HL = temp.trials(1).markers.HL;
                data_processed(s).trials(tr).markers.HR = temp.trials(1).markers.HR;      
            elseif strcmp(marker, 'HL')
                data_processed(s).trials(tr).markers.HR = temp.trials(1).markers.HR;
            elseif strcmp(marker, 'HR')
                data_processed(s).trials(tr).markers.HL = temp.trials(1).markers.HL;
            end

            % check for new handlebar problems
            temp_data_processed = struct('trials', data_processed(s).trials(tr), 'subject', data_processed(s).subject);
            temp_data_raw       = struct('trials', data_raw(s).trials(tr),       'subject', data_raw(s).subject);
            new_problems = collect_problems(temp_data_processed, temp_data_raw, fixes, handlebar_markers, jump_threshold, deviation_threshold);
            
            % check if problem marker is already there
            if ~isempty(new_problems)
                is_duplicate = ismember([new_problems.marker], [problems([problems.subject_idx] == s & [problems.trial_idx] == tr).marker]);
                new_problems = new_problems(~is_duplicate);
            end
            
            for np = 1:numel(new_problems)
                new_problems(np).subject_idx = s;
                new_problems(np).trial_idx   = tr;
            end
            % append to problem list
            problems = [problems(1:p), new_problems, problems(p+1:end)];
        end
    end  

    if is_done
        fprintf('  Exiting and saving progress\n');
        break;
    end
    p = p + 1;
end

close(h_fig);
fprintf('  Reviewed %d/%d problems\n', reviewed, numel(problems));

% apply validity flags from fixes to data
data_processed = apply_fixes(data_processed, fixes, check_markers);

% save
fprintf('  Saving data\n');
data = data_processed;
clear data_raw data_processed;
save(savepath, 'data', '-v7.3');

fprintf('--- Marker Validation complete ---\n');


%% Helper functions
function data = apply_fixes(data, fixes, all_markers)
    % Sets is_valid per marker on every trial.
    % Default: true for all markers in all_markers.
    % Overridden to false for any marker marked 'invalid' in fixes.

    num_s  = numel(data);
    num_tr = numel(data(1).trials);

    % aplly valid flag
    for s = 1:num_s
        for tr = 1:num_tr
            for m = 1:numel(all_markers)
                marker = all_markers(m);
                if isfield(data(s).trials(tr).markers, marker)
                    data(s).trials(tr).is_valid.(marker) = true;
                end
            end
        end
    end

    % apply invalid flag
    invalid_rows = strcmp(fixes.status, 'invalid');

    invalid_trials  = fixes.trial_id(invalid_rows);
    invalid_markers = fixes.marker(invalid_rows);

    for s = 1:num_s
        for tr = 1:num_tr
            trial_id = data(s).trials(tr).trial_name;
            match    = strcmp(invalid_trials, trial_id);
            if ~any(match); continue; end
            markers_to_invalidate = invalid_markers(match);
            for m = 1:numel(markers_to_invalidate)
                data(s).trials(tr).is_valid.(char(markers_to_invalidate(m))) = false;
            end
        end
    end

    % initialize all cut frames to nan
    for s = 1:num_s
        for tr = 1:num_tr
            data(s).trials(tr).metadata.cut_frame = nan;
        end
    end

    % restore trajectories from fixes table
    for row = 1:height(fixes)
        trial_id   = fixes.trial_id(row);
        marker     = char(fixes.marker(row));
        trajectory = fixes.trajectory{row};
        cut_frame  = fixes.cut_frame(row);
        % apply cut if present
        for s = 1:num_s
            for tr = 1:num_tr
                if strcmp(data(s).trials(tr).trial_name, trial_id)
                    data(s).trials(tr).markers.(marker) = trajectory;
                    if ~isnan(cut_frame)
                        if isnan(data(s).trials(tr).metadata.cut_frame)
                            % first marker with cut
                            data(s).trials(tr).metadata.cut_frame = cut_frame;
                        else
                            % 2nd marker with cut => take minimum
                            data(s).trials(tr).metadata.cut_frame = min(data(s).trials(tr).metadata.cut_frame, cut_frame);
                        end
                    end
                end
            end
        end
    end

    % cut trials if necessary
    for s = 1:num_s
        for tr = 1:num_tr
            trial = data(s).trials(tr);
            cut_frame = trial.metadata.cut_frame;
            if ~isnan(cut_frame)
                marker_names = fieldnames(trial.markers);
                % Slice marker timeseries
                for m = 1:numel(marker_names)
                    name = marker_names{m};
                    trial.markers.(name) = trial.markers.(name)(1:cut_frame, :);
                end
                data(s).trials(tr) = trial;
            end
            data(s).trials(tr).metadata.cut_frame = [];
        end
    end
end


function fixes = load_fixes(masterpath)
    % Loads marker validation fixes from masterpath.
    % Creates and saves an empty fixes table if none exists.

    filepath = fullfile(masterpath, 'fixes.mat');

    if exist(filepath, 'file')
        load(filepath, 'fixes');
    else
        fixes = table( ...
            string.empty(0,1), ...
            string.empty(0,1), ...
            string.empty(0,1), ...
            {}, ...
            nan(0,1), ...
            'VariableNames', {'trial_id', 'marker', 'status', 'trajectory', 'cut_frame'});
        save(filepath, 'fixes');
    end
end


function fixes = update_fixes(fixes, trial_id, marker, action, trajectory, masterpath, cut_frame)
    % Updates fixes table and saves to disk.

    match = strcmp(fixes.trial_id, trial_id) & strcmp(fixes.marker, marker);

    if any(match)
        fixes.status(match)   = {action};
        fixes.trajectory(match) = {trajectory};
        fixes.cut_frame(match)  = cut_frame;
    else
        fixes = [fixes; {trial_id, marker, action, {trajectory}, cut_frame}];
    end

    filepath = fullfile(masterpath, 'fixes.mat');
    save(filepath, 'fixes');
end
% Script validates the launch, feetup and stop of the bike trial.
% To undo any set events: Open events, delete the row and use following code to save changes:
%     save(fullfile(masterpath, 'events.mat'), 'events');

clear; close all; clc;
project_setup


%% Settings
protocol = "WI";

% skip showing verified trials
skip_verified    = true; % false = look at all trials

% define where to start (default is 1 for both)
start_subject = 1;
start_trial = 1;

should_save_plot = false;


%% Preparations
outpath = fullfile("data", "out", protocol);
masterpath = fullfile("data", "master", protocol);

% load data
datapath = fullfile(outpath, "data_segmented.mat");
load(datapath, 'data');
savepath = datapath;
%%
% get file that stores verified events
data = get_master_events(data, masterpath);

fs = get_fs(data);


%% Manual Segmentation
fprintf(' --- Manual Segmentation starting --- \n');

% calculate progress
all_trials = vertcat(data.trials);
num_verified = sum([all_trials.is_verified] == 1);
total_trials = numel(all_trials);


fprintf('  Progress: %d out of %d trials verified ---\n', num_verified, total_trials);

% Setup figure
h_fig = figure('Name', 'Manual Verification', 'Units', 'normalized', 'Position', [0 0 1 1]);

num_subjects = numel(data);
for s = start_subject:num_subjects
    segmentation  = data(s).segmentation;
    fz_threshold = segmentation.fz_threshold;
    fz_feetup_n  = segmentation.fz_feetup_n;

    subject_name = data(s).subject;

    num_trials = numel(data(s).trials);
    for t = start_trial:num_trials
        trial = data(s).trials(t);
        is_verified = trial.is_verified;

        % skip if already verified
        if skip_verified && is_verified == 1
            continue; 
        end

        % manual verification
        user_done = false;
        selected_line = '';

        while ~user_done
            generate_plot(h_fig, trial, fs);
            try
                [x_click, ~, button] = ginput(1);
            catch
                fprintf('  ERROR: Saving previous trials.\n')
                update_master_events(trial, masterpath);
                save(savepath, 'data', '-v7.3');
                return;
            end

            % handling keyboard and mouse input
            [trial, user_done, should_exit, selected_line] = verify_trial(...
                trial, fs, button, x_click, selected_line, fz_threshold, fz_feetup_n);       

            if should_exit
                close(h_fig);
                fprintf('  EXIT: Saving previous trials.\n')

                data(s).trials(t) = trial;
                update_master_events(trial, masterpath);
                save(savepath, 'data', '-v7.3');

                % calculate progress
                all_trials = vertcat(data.trials);
                num_verified = sum([all_trials.is_verified] == 1);
                total_trials = numel(all_trials);
                fprintf('  Progress: %d out of %d trials verified.\n', num_verified, total_trials);

                return;
            end
        end
       
        if should_save_plot
            subject_name = data(s).subject;
            trial_id = trial.metadata.identifier;
            save_plot(h_fig, protocol, 'verified_plots', subject_name, trial_id);
        end

        % Save plot
        update_master_events(trial, masterpath);
        data(s).trials(t) = trial;
    end
end
close(h_fig);

% save data
fprintf('  Saving data\n');
save(savepath, 'data', '-v7.3');

fprintf(' --- Manual Segmentation complete --- \n');


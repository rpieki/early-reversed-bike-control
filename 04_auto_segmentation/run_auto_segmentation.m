% Script finds launch, feetup and stop of the bike trial automatically.
clear; close all; clc;
project_setup


%% Settings
protocol = "WI";

% detection parameters
noise_time      = 500;  % ms % static window at trial start used to estimate baseline noise
vy_sustain_time = 200;  % ms % forward velocity must exceed threshold continuously to confirm scoot/launch
fz_feetup_time  = 100;  % ms % both feet must remain above ground threshold continuously to confirm liftoff

vy_margin     = 15;   % mm/s % buffer added added to static velocity to detect scoot/launch
launch_factor = 10;   % launch must exceed launch_factor * resting baseline
fz_margin     = 20;   % mm   % buffer added added to ground level to detect feet up
percentile    = 90;   % percentile of data to define the ground level or velocity baseline

should_save_plots = true;
num_processes = 8;   % workers for parallel computing


%% Preparations
outpath    = fullfile("data", "out", protocol);
masterpath = fullfile("data", "master", protocol);
savepath   = fullfile(outpath, 'data_segmented.mat');

% load data
load(fullfile(outpath, "data_validated.mat"), 'data');

% load and save settings
settingspath = fullfile(masterpath, "settings.mat");
load(settingspath, 'settings');
settings.noise_time_ms      = noise_time;
settings.vy_sustain_time_ms = vy_sustain_time;
settings.fz_feetup_time_ms  = fz_feetup_time;
settings.vy_margin_mm_per_s = vy_margin ;
settings.launch_factor      = launch_factor;
settings.fz_margin_mm       = fz_margin ;
settings.percentile         = percentile;
save(settingspath, 'settings');

% setup parallel computing
if isempty(gcp('nocreate'))
    parpool(num_processes); 
end

fs = get_fs(data);
% convert times to frames
noise_frames      = time2frames(noise_time, fs);
vy_sustain_frames = time2frames(vy_sustain_time, fs);
fz_feetup_frames  = time2frames(fz_feetup_time, fs);


%% Auto Segmentation
fprintf(' --- Auto Segmentation starting --- \n');

[data.segmentation] = deal(struct());

num_subjects = numel(data);
parfor s = 1:num_subjects
    s_data = data(s);

    % calculate thresholds
    [vy_baseline, fz_baseline] = get_baselines(s_data, noise_frames, percentile, fs);

    vy_scoot     = vy_baseline + vy_margin;         % scoot
    vy_launch    = vy_baseline + launch_factor * vy_margin;     % committed push-off
    fz_threshold = fz_baseline + fz_margin;         % feet up

    % detect events
    launches = detect_launch(s_data, fs, vy_scoot, vy_launch, vy_sustain_frames);
    feetups = detect_feetup(s_data, launches, fz_threshold, fz_feetup_frames);
    stops = detect_stop(s_data, feetups, fz_threshold);

    num_trials = numel(s_data.trials);
    for t = 1:num_trials
        end_frame = size(s_data.trials(t).markers.Back, 1);

        % store event frames in data
        s_data.trials(t).events_auto.launch_idx  = launches(t);
        s_data.trials(t).events_auto.feetup_idx  = feetups(t);
        s_data.trials(t).events_auto.stop_idx    = stops(t);
        s_data.trials(t).events_auto.end_idx     = end_frame;
        
        s_data.trials(t).is_verified = 0;
        s_data.trials(t).events_verified = s_data.trials(t).events_auto;

        if should_save_plots
            h_fig = figure('Visible', 'off', 'Units', 'normalized', 'Position', [0 0 1 1]);
            s_name = data(s).subject;
            trial_id = s_data.trials(t).metadata.identifier;
            generate_plot(h_fig, s_data.trials(t), fs);
            save_plot(h_fig, protocol, 'auto_plots', s_name, trial_id);
            close(h_fig);
        end
    end

    % Save segmentation data
    segmentation = struct(...
    'fz_threshold', fz_threshold, ...
    'fz_feetup_n',  fz_feetup_frames);

    s_data.segmentation = segmentation;

    data(s) = s_data;
end

% save data
fprintf('  Saving data\n');
save(savepath, 'data', '-v7.3');

fprintf(' --- Auto Segmentation complete --- \n');
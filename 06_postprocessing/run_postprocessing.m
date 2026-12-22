% Scripts applies filter and calculates most important quantities.
clear; close all; clc;
project_setup


%% Settings
protocol = "WI";

custom_threshold = 6500; %mm
fc = 6;  % Hz, cutoff frequency for Butterworth filter


%% Preparations
outpath    = fullfile("data", "out", protocol);
masterpath = fullfile("data", "master", protocol);
savepath  = fullfile(outpath, "data_final.mat");

% load data
load(fullfile(outpath, "data_segmented.mat"), 'data');

% load master calibrations
load(fullfile("data", "out", "master_calibration", "master_models.mat"), 'models');
% load ans save settings
settingspath = fullfile(masterpath, "settings.mat");
load(settingspath, 'settings');
settings.custom_threshold_mm = custom_threshold;
settings.fc_Hz               = fc;
save(settingspath, 'settings');

% define marker groups
frame_markers     = ["HM", "Back", "BL", "BR", "Seat"];
handlebar_markers = ["HL", "HR"];
all_markers       = [frame_markers, handlebar_markers];

% setup parallel computing
num_processes = 8;   % workers for parallel computing
if isempty(gcp('nocreate'))
    parpool(num_processes); 
end

fs = get_fs(data);

%% Postprocessing
fprintf('--- Postprocessing starting ---\n');

num_subjects = numel(data);

parfor s = 1:num_subjects
    s_data = data(s);
    calibrations = create_trial_calibrations(s_data, frame_markers, handlebar_markers, models);

    num_trials = numel(data(s).trials);
    for tr = 1:num_trials
        trial = data(s).trials(tr);
        calibration = calibrations(tr);
        % choose master model by bike type
        bike_type = trial.metadata.bike;
        model     = models.(bike_type);

        % apply Butterworth filter to all markers
        trial = butterworth_filter(trial, fs, fc, all_markers);

        % calculate angles 3D
        trial.signals.steering = calculate_steering_3D(trial, model, calibration);
        trial.signals.roll     = calculate_roll_3D(trial, model, calibration);
        % baseline 2D
        trial.signals.steering_2d = calculate_steering(trial);
        trial.signals.roll_2d     = calculate_roll(trial);
        % calculates deviation
        trial.signals.deviation = calculate_deviation(trial, model, calibration, true);
        trial.signals.signed_deviation = calculate_deviation(trial, model, calibration, false);

        trial.events_custom.stop6500mm = add_custom_stop(trial, custom_threshold);

        data(s).trials(tr).markers = trial.markers;
        data(s).trials(tr).signals = trial.signals;
        data(s).trials(tr).events_custom = trial.events_custom;
    end
end

% Save
fprintf('  Saving data\n');
save(savepath, 'data', '-v7.3');

fprintf('--- Postprocessing complete ---\n');
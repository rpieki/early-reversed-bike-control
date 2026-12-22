% Script handles missing markers and reconstructs bike markers.
clear; close all; clc;
project_setup


%% Settings
protocol = "WI";     % experimental protocol

% max gap length to use linear interpolation 
interpolate_short = 20;  % ms
interpolate_long  = 120; % ms
% savitzky-golay filter window size
sg_window = 13; % frames
% reconstruction threhsold
tolerance_frame        = 10; % mm, overwrite raw trajectory only if deviation exceeds this
tolerance_handlebars   = 10; % mm
tolerance_angle        = 10; % degree
tolerance_radius_axial = 25; % mm

use_cache     = false;  % uses cached subjects
num_processes = 8;     % workers for parallel computing


%% Preparations
outpath    = fullfile("data", "out", protocol);
masterpath = fullfile("data", "master", protocol);
savepath   = fullfile(outpath, 'data_processed.mat');

% load data
load(fullfile(outpath, 'data_raw.mat'), 'data');

% load master bike models
load(fullfile("data", "out", "master_calibration", "master_models.mat"), 'models');
% load necessary csv: list of relevant markers, missing markers and manual marker fixes
relevant_markers = readtable(fullfile(masterpath, 'relevant_markers.csv')).marker_name;
missing_markers  = readtable(fullfile(masterpath, 'missing_markers.csv'), 'Delimiter', ',', 'VariableNamingRule', 'preserve');
marker_fixes     = readtable(fullfile(masterpath, 'marker_fixes.csv'), 'Delimiter', ',', 'VariableNamingRule', 'preserve');
% save settings
settings.interpolate_long_ms       = interpolate_long;
settings.interpolate_short_ms      = interpolate_short;
settings.sg_window_frames          = sg_window;
settings.tolerance_handlebars_mm   = tolerance_handlebars;
settings.tolerance_frame_mm        = tolerance_frame;
settings.tolerance_angle_deg       = tolerance_angle;
settings.tolerance_radius_axial_mm = tolerance_radius_axial;
save(fullfile(masterpath, "settings.mat"), 'settings');

% setup cache structure to skip already processed subjects
cache_path = fullfile(outpath, "cache_preprocessing");
if ~exist(cache_path, 'dir')
    mkdir(cache_path); 
end

% define marker groups
frame_markers     = ["HM", "Back", "BL", "BR", "Seat"];
handlebar_markers = ["HL", "HR"];

% setup parallel computing
if isempty(gcp('nocreate'))
    parpool(num_processes); 
end

fs = get_fs(data); % get sampling frequency of trials

%% Preprocessing
fprintf('--- Preprocessing starting---\n');

num_subjects = numel(data);
parfor s = 1:num_subjects
    s_data = data(s);
    s_name = s_data.subject;

    % skipping cached subjects 
    cache_file = fullfile(cache_path, s_name + ".mat");
    if isfile(cache_file) && use_cache
        fprintf('  Skipping cached %s\n', s_name);
        cached_data = load(cache_file, 's_data');
        data(s) = cached_data.s_data;
        continue;
    end

    % find missing marker
    s_data = detect_missing_marker(s_data, relevant_markers);
    % replace missing marker
    s_data = solve_missing_marker(s_data, relevant_markers, missing_markers);
    % fix markers manual
    s_data = apply_marker_fixes(s_data, marker_fixes);

    % fill small gaps for all markers
    s_data = fill_gaps(s_data, fs, interpolate_short);
    % create trial calibrations
    calibrations = create_trial_calibrations(s_data, frame_markers, handlebar_markers, models);
    % reconstruct bike frame
    s_data = filter_frame(s_data, calibrations, frame_markers, tolerance_frame);
    s_data = fill_gaps(s_data, fs, interpolate_short);
    s_data = reconstruct_frame(s_data, calibrations, frame_markers);
    % reconstruct bike handlebar
    s_data = filter_handlebar(s_data, calibrations, models, frame_markers, ...
        tolerance_handlebars, tolerance_angle, tolerance_radius_axial);
    s_data = fill_gaps(s_data, fs, interpolate_short);
    s_data = reconstruct_handlebar(s_data, calibrations, models, frame_markers);
    % fill larger gaps for all markers
    s_data = fill_gaps(s_data, fs, interpolate_long);
    
    % smooth jitter with savitzky-golay filter 
    s_data = remove_jitter(s_data, sg_window);

    parsave(cache_file, s_data);
    data(s) = s_data;
end

% Save data
fprintf('  Saving data\n');
save(savepath, 'data', '-v7.3');

fprintf('--- Preprocessing complete ---\n');


%% Helper function for parfor loop
function parsave(filepath, s_data)
    save(filepath, 's_data', '-v7.3');
end

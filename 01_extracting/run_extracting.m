% Script transforms c3d files to a matlab struct with a pre-defined structure.
clear; close all; clc;
project_setup


%% Settings
protocol = "WI"; % or master_calibration

get_training = false;   % true -> gets only training, 
                        % false -> removes training trials

num_processes = 8;      % workers for parallel computing


%% Preparation
masterpath = fullfile("data", "master", protocol);

% get all subject folder in the raw data
subject_paths = get_subjectpaths(protocol);

% Load necessary csv: trials master list and list of markers to extract
trials_table     = readtable(fullfile(masterpath, 'trials.csv'), 'VariableNamingRule', 'preserve');
relevant_markers = readtable(fullfile(masterpath, 'relevant_markers.csv')).marker_name;

savepath = fullfile("data", "out", protocol);
if ~exist(savepath, 'dir')
    mkdir(savepath);
end
savepath = fullfile(savepath, 'data_raw.mat');

% setup parallel computing
if isempty(gcp('nocreate'))
    parpool(num_processes); 
end


%% Extracting Data
fprintf('--- Extracting starting---\n');

num_subjects = numel(subject_paths);
% define storage struct
data = repmat(struct('subject', '', 'trials', []), num_subjects, 1);

parfor s = 1:num_subjects
    subject_name = subject_paths(s).name;
    subject_path = fullfile(subject_paths(s).folder, subject_name); 
   
    % load subject data to struct
    trials = get_subject(subject_path, relevant_markers);
    
    % store retrieved data
    data(s).subject = subject_name;
    data(s).trials = trials;

    % prepare data
    data(s) = map_metadata(data(s), trials_table);
    data(s) = organize_trials(data(s));
    data(s) = get_data(data(s), {'RB-Training', 'NB-Training'}, get_training);
end

% Save data
fprintf("  Saving data\n")
save(savepath, 'data', '-v7.3');

fprintf('--- Extracting complete---\n');


%% Helper functions
function subject_folders = get_subjectpaths(protocol)
    % Gets all subjects folder paths for the specified protocol and sorts them by their subject number.

    filepath = fullfile("data", "raw", protocol);
    % get all folders of given filepath     
    items = dir(filepath);                                       
    folders = items([items.isdir]);
    % remove system folders thus keeping only subjects' folderpaths
    subject_folders = folders(~ismember({folders.name}, {'.', '..'}));
    
    % sort the folders by subject number
    names = {subject_folders.name};
    numbers = str2double(regexp(names, '\d+', 'match', 'once')); % extracts subject number from folder, "S7" -> 7
    [~, sort_idx] = sort(numbers);
    subject_folders = subject_folders(sort_idx);
end
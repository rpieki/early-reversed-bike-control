% Script analyses distances for the normal baseline and post bike trials to define a useable max distance.
clear; close all; clc;
project_setup


%% Settings
protocol = "WI";


% Preparations
data_path = fullfile("data", "out", protocol, 'data_final.mat');
load(data_path, 'data');

trial_types = {'NB-R0', 'NB-R8'};

%% Calculate distances

nb_trials = get_data(data, trial_types);
launch_trials = cut_data(nb_trials, "launch", "stop"); % launch -> stop
feetup_trials = cut_data(nb_trials, "feetup", "stop"); % feetup -> stop

launch_distances = get_feature(launch_trials, @calculate_distance);
feetup_distances = get_feature(feetup_trials, @calculate_distance);

launch_distances = cell2mat(vertcat(launch_distances{:}));
feetup_distances = cell2mat(vertcat(feetup_distances{:}));

%% Mask
mask = launch_distances <= 3000;
feetup_distances(mask) = nan;
launch_distances(mask) = nan;

%% Plots
plot_distances(launch_distances,  "launch -> stop")
plot_distances(feetup_distances, "feetup -> stop")

function plot_distances(distances, text)
    figure;
    sgtitle(text)
    
    subplot(1,2,1);
    hold on;
    histogram(distances,'BinWidth',250)
    xlabel('Distance (m)');
    ylabel('Count');
    
    subplot(1,2,2);
    hold on;
    [f, x] = ecdf(distances);
    stairs(x, f);
    xlabel('Distance (m)'); ylabel('Cumulative proportion');
end

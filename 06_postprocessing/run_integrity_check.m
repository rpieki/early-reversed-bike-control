% Script checks kinematic integrity of processed data.
clear; close all; clc;
project_setup


%% Settings
protocol  = "WI";


% Preparations
load(fullfile("data", "out", protocol, "data_final.mat"), 'data');
data = cut_data(data, "feetup", "stop6500mm"); % cut to anaylsis window

n_subjects = numel(data);
n_trials   = numel(data(1).trials);


%% HL/HR lateral swap check
fprintf('--- Swap Check ---\n');

for s = 1:n_subjects
    s_data = data(s);
    for t = 1:n_trials
        markers = s_data.trials(t).markers;
        HL = markers.HL;
        HR = markers.HR;
        HM = markers.HM;
        BL = markers.BL;
        BR = markers.BR;

        lateral = median(BR, 1, 'omitnan') - median(BL, 1, 'omitnan');
        lateral = lateral / norm(lateral);

        HL_lat = median((HL - HM) * lateral', 'omitnan');
        HR_lat = median((HR - HM) * lateral', 'omitnan');

        if HL_lat > HR_lat
            fprintf('  %s | Trial %d - SWAPPED (HL=%.1f, HR=%.1f)\n', ...
                s_data.subject, t, HL_lat, HR_lat);
        end
    end
end


%% Kinematic check (roll and steering)
distances = cells2matrix(get_feature(data, @calculate_distance)) / 1000;

steering      = apply_operation(get_feature(data, @get_steering), @abs);
steering_max = cells2matrix(apply_operation(steering, @max));
steering_nauc = cells2matrix(apply_operation(steering, @trapz)) ./ distances;

roll      = apply_operation(get_feature(data, @get_roll), @abs);
roll_max     = cells2matrix(apply_operation(roll, @max));
roll_nauc = cells2matrix(apply_operation(roll, @trapz)) ./ distances;

% plot
labels = arrayfun(@(s) sprintf('S%d', s), 1:n_subjects, 'UniformOutput', false);

figure('Name', 'Kinematic integrity: max value');
subplot(1,2,1);
scatter(repmat(1:n_trials, n_subjects, 1)', steering_max', 'filled');
title('Steering max [deg]'); xlabel('Trial'); ylabel('deg'); legend(labels, 'Location', 'bestoutside');

subplot(1,2,2);
scatter(repmat(1:n_trials, n_subjects, 1)', roll_max', 'filled');
title('Roll max [deg]'); xlabel('Trial'); ylabel('deg'); legend(labels, 'Location', 'bestoutside');

figure('Name', 'Kinematic integrity: sum');
subplot(1,2,1);
scatter(repmat(1:n_trials, n_subjects, 1)', steering_nauc', 'filled');
title('Steering nAUC'); xlabel('Trial'); ylabel('nAUC'); legend(labels, 'Location', 'bestoutside');

subplot(1,2,2);
scatter(repmat(1:n_trials, n_subjects, 1)', roll_nauc', 'filled');
title('Roll nAUC'); xlabel('Trial'); ylabel('nAUC'); legend(labels, 'Location', 'bestoutside');



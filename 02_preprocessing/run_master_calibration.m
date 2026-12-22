% Scripts creates the master bike model based on specially recorded trials.
clear; close all; clc;
project_setup


%% Settings
% Do not change the order
frame_markers     = ["HM", "Back", "BL", "BR", "Seat"]; % can remove Seat
handlebar_markers = ["HL", "HR", "Front"]; % can remove Front
roll_markers      = ["BL", "BR", "Back", "Seat"]; % can remove Seat

% Preparations
masterpath = fullfile("data", "out", "master_calibration");
data_path = fullfile(masterpath, "data_raw.mat");
load(data_path, 'data');
savepath = fullfile(masterpath, "master_models.mat");

% prepare trials
fs = get_fs(data);
data = fill_gaps(data, fs, Inf, [], true); % master trials have only few gaps to start with


%% Create NB and RB bike models
nb_static = get_trials(data, "NB-Static");
rb_static = get_trials(data, "RB-Static");

model_NB = create_bike_model(nb_static, frame_markers, handlebar_markers);
model_RB = create_bike_model(rb_static, frame_markers, handlebar_markers);

models.NB = model_NB;
models.RB = model_RB;


%% Define NB and RB steering NB and RB
% find steering axes
nb_steering = get_trials(data, "NB-Steering");
rb_steering = get_trials(data, "RB-Steering");

nb_steering_axis = create_steering_axis(nb_steering, model_NB, frame_markers, handlebar_markers);
rb_steering_axis = create_steering_axis(rb_steering, model_RB, frame_markers, handlebar_markers);

models.NB.steering_axis = nb_steering_axis;
models.RB.steering_axis = rb_steering_axis;

% calculate the true rotational center of the steering
models.RB.hm_offset = calculate_hm_offset(rb_steering, models.RB, frame_markers, handlebar_markers);
models.NB.hm_offset = calculate_hm_offset(nb_steering, models.NB, frame_markers, handlebar_markers);

% calculate steering geometry
models.NB.HLHR_distance = calculate_HLHR_distance(models.NB);
models.RB.HLHR_distance = calculate_HLHR_distance(models.RB);


%% Define NB and RB roll axis
nb_roll = get_trials(data, "NB-Roll");
[nb_roll_axis, nb_roll_axis_point] = create_roll_axis(nb_roll, model_NB, roll_markers);
models.NB.roll_axis = nb_roll_axis;
models.NB.roll_axis_point = nb_roll_axis_point;

rb_roll = get_trials(data, "RB-Roll");
[rb_roll_axis, rb_roll_axis_point] = create_roll_axis(rb_roll, model_RB, roll_markers);
models.RB.roll_axis = rb_roll_axis;
models.RB.roll_axis_point = rb_roll_axis_point;


%% Save master bike models to disc
save(savepath, 'models');


%% Helper functions
function model = create_bike_model(static_trial, frame_markers, handlebar_markers)
    % Determines master model for a bike transforming coordinates into the local system of the bike.
    
    % average markers
    frame = get_markers(static_trial, frame_markers, 1:3);
    frame = median(frame, 1);

    handlebar = get_markers(static_trial, handlebar_markers, 1:3);
    handlebar = median(handlebar, 1);

    HM   = frame(:, :, 1); 
    Back = frame(:, :, 2);
    BL   = frame(:, :, 3);
    BR   = frame(:, :, 4);

    % define local bike coordinate system
    origin_lab = HM;
    y_axis  = (HM - Back) / norm(HM - Back);
    lateral = (BR - BL) / norm(BR - BL);
    
    % use Gram-Schmidt for 90° angles
    x_axis = (lateral - dot(lateral, y_axis) * y_axis) / norm(lateral - dot(lateral, y_axis) * y_axis);
    z_axis = cross(x_axis, y_axis);
    
    % transformation matrix and translation
    transform_matrix = [x_axis', y_axis', z_axis'];

    model.transform_matrix = transform_matrix;
    model.origin_lab       = HM;

    % transform into local coord system
    model.frame     = transform_system(frame, transform_matrix, origin_lab);
    model.handlebar = transform_system(handlebar, transform_matrix, origin_lab);
    
    model.frame(:, :, 1) = [0, 0, 0]; % set HM as origin
    model.frame_markers = frame_markers;
    model.handlebar_markers = handlebar_markers;
    % local and lab gravity z-axis
    model.gravity = [0, 0, 1];
end


function steering_axis = create_steering_axis(steering_trial, model, frame_markers, handlebar_markers)
    % Finds the steering axis of a bike via PCA of the handlebar markers.
    
    % prepares the handlebar trajectory from the handlebar markers
    handlebar_trajectory = get_local_trajectory(steering_trial, model, frame_markers, handlebar_markers);
    handlebar_trajectory_centered = handlebar_trajectory -  mean(handlebar_trajectory, 1);
    
    % merge all points
    handlebar_trajectory_permuted = permute(handlebar_trajectory_centered, [1, 3, 2]);
    all_points = reshape(handlebar_trajectory_permuted, [], 3);

    % PCA to find steering axis
    [coefficients, ~] = pca(all_points);

    % 3rd column is normal vector of plane = steering axis
    steering_axis = coefficients(:, 3);
    
    % check if steering axis is in positive direction
    if steering_axis(3) < 0
        steering_axis = -steering_axis;
    end
    % normalize
    steering_axis = steering_axis / norm(steering_axis);
end


function hm_offset = calculate_hm_offset(steering_trial, model, frame_markers, handlebar_markers)
    % Finds the true rotational center in the local bike coordinate system.
    % Fits a circle to each handlebar marker and averages the centers. Using multiple markers avoids eccentric bias.

    trajectory = get_local_trajectory(steering_trial, model, frame_markers, handlebar_markers);

    % project onto 2D plane orthogonal to steering axis
    plane_basis = null(model.steering_axis(:)');

    centers = zeros(size(trajectory, 3), 3);

    for m = 1:size(trajectory, 3)
        marker_name = handlebar_markers(m);
        if marker_name == "Front"
            continue  % Front center is shifted on RB due to gear offset
        end
        
        points    = squeeze(trajectory(:, :, m));
        points_2d = points * plane_basis;

        A   = [2*points_2d, ones(size(points_2d, 1), 1)];
        B   = sum(points_2d .^ 2, 2);
        sol = A \ B;

        centers(m, :) = [sol(1), sol(2)] * plane_basis';
    end

    hm_offset = mean(centers, 1);
end


function HLHR_distance = calculate_HLHR_distance(model)
    % Calculates HL-HR distance from static model

    HL = squeeze(model.handlebar(:, :, 1));
    HR = squeeze(model.handlebar(:, :, 2));
    HLHR_distance = norm(HL - HR);
end


function [roll_axis, roll_axis_point] = create_roll_axis(roll_trial, model, roll_markers)
    % Finds the roll axis of a bike via PCA from the roll markers.

    roll_trajectory_lab = get_markers(roll_trial, roll_markers);

    roll_trajectory_centered = roll_trajectory_lab -  mean(roll_trajectory_lab, 1);
    
    % merge all points
    roll_trajectory_permuted = permute(roll_trajectory_centered, [1, 3, 2]);
    all_points = reshape(roll_trajectory_permuted, [], 3);
    
    % use PCA to find axis around the frame was tilted
    [coefficients, ~] = pca(all_points);
    roll_axis_lab = coefficients(:, 3);

    roll_axis = model.transform_matrix' * roll_axis_lab;
    roll_axis = roll_axis / norm(roll_axis);
    
    % check that roll axis is pointed forward
    if roll_axis(2) < 0
        roll_axis = -roll_axis;
    end

    roll_trajectory_local = get_local_trajectory(roll_trial, model, model.frame_markers, roll_markers);

    plane_basis = null(roll_axis(:)');
    num_markers = size(roll_trajectory_local, 3);
    centers = zeros(num_markers, 3);
    for m = 1:num_markers
        points    = squeeze(roll_trajectory_local(:, :, m));
        points_2d = points * plane_basis;
        A   = [2*points_2d, ones(size(points_2d, 1), 1)];
        B   = sum(points_2d .^ 2, 2);
        sol = A \ B;
        centers(m, :) = [sol(1), sol(2)] * plane_basis';
    end
    roll_axis_point = mean(centers, 1);
end


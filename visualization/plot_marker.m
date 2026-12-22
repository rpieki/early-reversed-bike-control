function plot_marker(source, marker, vertical, horizontal, subject, trial)
    % Plots marker from data or directly from the c3d file.
    %   source : data struct with subjects and trials or path to the c3d file
    %   marker : name of the marker to plot (e.g. "Back", "HM")
    %   vertical : dimension for the vertical axis ("t", "x", "y", or "z", "vx", "vy", "vz", "ax", "ay", "az")
    %   horizontal : dimension for the horizontal axis ("t", "x", "y", or "z")
    %   subject : subject index, only for data source (optional, default is 1)
    %   trial : trial name or index, only for data source (optional, default is 1)

    if ischar(source) || isstring(source)
        % load directly from c3d file
        c3d = ezc3dRead(source);
        fs  = c3d.parameters.POINT.RATE.DATA;
        marker_names = c3d.parameters.POINT.LABELS.DATA;
        marker_idx   = find(strcmpi(marker_names, marker), 1);
        if isempty(marker_idx)
            error('Marker %s not found.', marker);
        end
        marker_data = squeeze(c3d.data.points(1:3, marker_idx, :))'; % [N_frames x 3]
        [~, trial_name, ~] = fileparts(source);
    else
        % load from data struct
        if nargin < 5 || isempty(subject)
            subject = 1;
        end
        if nargin < 6 || isempty(trial)
            trial   = 1; 
        end

        trials = source(subject).trials;
        if ~isnumeric(trial)
            trial_index = find(strcmpi({trials.trial_name}, trial), 1);
        else
            all_metadata = [trials.metadata];
            trial_index  = find([all_metadata.absolute_order] == trial, 1);
        end
        trial_data  = trials(trial_index);
        trial_name  = trial_data.trial_name;
        fs          = trial_data.sampling_frequency;
        marker_data = trial_data.markers.(marker);
    end

    [vertical_data, vertical_label] = get_axis_data(vertical, marker_data, fs);
    [horizontal_data, horizontal_label] = get_axis_data(horizontal, marker_data, fs);

    % Plot marker
    figure('Name', trial_name);
    plot(horizontal_data, vertical_data, 'LineWidth', 2);
    xlim([horizontal_data(1), horizontal_data(end)]);
    set(gca, 'FontSize', 12);
    xlabel(horizontal_label, 'FontSize', 14);
    ylabel(vertical_label, 'FontSize', 14);
    title(sprintf('%s: %s vs %s', marker, vertical, horizontal), 'FontSize', 16);
    grid on;
end


function [axis_data, axis_label] = get_axis_data(dim, marker_data, fs)
    switch dim
        case 't'
            num_frames = size(marker_data, 1);
            axis_data = (0:num_frames-1)' / fs;
            axis_label = 'Time (s)';
        case 'f'
            num_frames = size(marker_data, 1);
            axis_data = (0:num_frames-1)';
            axis_label = 'Frame';
        case 'x'
            axis_data = marker_data(:, 1);
            axis_label = 'X Position (mm)';
        case 'y'
            axis_data = marker_data(:, 2);
            axis_label = 'Y Position (mm)';
        case 'z'
            axis_data = marker_data(:, 3);
            axis_label = 'Z Position (mm)';
        case 'v'
            vx = calculate_derivative(marker_data(:, 1), fs, 1, false);
            vy = calculate_derivative(marker_data(:, 2), fs, 1, false);
            vz = calculate_derivative(marker_data(:, 3), fs, 1, false);
            axis_data = sqrt(vx.^2 + vy.^2 + vz.^2);
            axis_label = 'Velocity (mm/s)';
        case 'vx'
            axis_data = calculate_derivative(marker_data(:, 1), fs, 1, false);
            axis_label = 'X Velocity (mm/s)';
        case 'vy'
            axis_data = calculate_derivative(marker_data(:, 2), fs, 1, false);
            axis_label = 'Y Velocity (mm/s)';
        case 'vz'
            axis_data = calculate_derivative(marker_data(:, 3), fs, 1, false);
            axis_label = 'Z Velocity (mm/s)';
        case 'ax'
            axis_data = calculate_derivative(marker_data(:, 1), fs, 2, false);
            axis_label = 'X Acceleration (mm/s^2)';
        case 'ay'
            axis_data = calculate_derivative(marker_data(:, 2), fs, 2, false);
            axis_label = 'Y Acceleration (mm/s^2)';
        case 'az'
            axis_data = calculate_derivative(marker_data(:, 3), fs, 2, false);
            axis_label = 'Z Acceleration (mm/s^2)';
        otherwise
            error('Unknown dimension %s.', dim);
    end
end
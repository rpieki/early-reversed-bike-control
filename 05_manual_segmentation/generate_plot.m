function generate_plot(h_fig, trial, fs)
    % Plots forward distance, forward velocity, foot heights and segmentation event (launch, feetup, stop).

    cutoff = 6;  % Hz
    [b, a] = butter(2, cutoff / (fs/2), 'low');
    
    % clear previous trial
    clf(h_fig);

    trial_id = trial.metadata.identifier;
    events_auto = trial.events_auto;
    events_verified = trial.events_verified;
    marker_data = trial.markers;
   
    y = marker_data.Back(:, 2);
    y = y - y(1); % subtract the starting position to make the origin 0
    vy = calculate_derivative(y, fs, 1, false);
    vy = filtfilt(b, a, vy);
    vy = max(vy, 0); % ignore backward motion
    frz = get_marker(marker_data, "FR", 3);
    flz = get_marker(marker_data, "FL", 3);

    num_frames = numel(y);
    timepoints = (0:num_frames-1)' / fs;
    
    % create figure
    if trial.is_verified == 1
        status = 'VERIFIED';
    else
        status = 'UNVERIFIED';
    end

    figure_title = sprintf('%s (%s)', trial_id, status);
    h_fig.Name = figure_title;

    set(h_fig, 'Units', 'normalized');
    
    % plot distance
    subplot(3, 1, 1);
    set(gca, 'Position', [0.1 0.72 0.85 0.22]);
    plot(timepoints, y, 'k', 'LineWidth', 2);
    hold on;
    draw_events(events_auto, fs);
    draw_events(events_verified, fs);
    yticks(0:1000:max(y));
    ylabel('Distance (mm)');
    xlim([0, timepoints(end)]);
    grid on;
    set(gca, 'XMinorTick', 'on')
    title('Y Position of Back Marker');

    % plot velocity
    subplot(3, 1, 2);
    set(gca, 'Position', [0.1 0.42 0.85 0.22]);
    plot(timepoints, vy, 'k', 'LineWidth', 2);
    hold on;
    draw_events(events_auto, fs);
    draw_events(events_verified, fs);
    yline(0, 'r', 'LineWidth')
    ylabel('Velocity (mm/s)');
    xlim([0, timepoints(end)]);
    grid on;
    set(gca, 'XMinorTick', 'on')
    title('Y Velocity of Back Marker');
    
    % plot feet heights
    subplot(3, 1, 3);
    set(gca, 'Position', [0.1 0.12 0.85 0.22]);
    plot(timepoints, flz, 'b:', 'DisplayName', 'FL_z', 'LineWidth', 2);
    hold on;
    plot(timepoints, frz, 'r:', 'DisplayName', 'FR_z', 'LineWidth', 2);
    draw_events(events_auto, fs);
    draw_events(events_verified, fs);
    hold off;
    title('Z Position of Left and Right Foot Marker Foot Height');
    ylabel('Foot Height (mm)');
    xlim([0, timepoints(end)]);
    legend('show', 'Location', 'best');
    grid on;
    set(gca, 'XMinorTick', 'on')

    annotation(h_fig, 'textbox', [0 0 1 0.03], ...
    'String', ['[1] Launch   [2] FeetUp   [3] Stop   ' ...
               '[4] Auto-Stop   [r] Reset   [u] Unverify   ' ...
               '[p] Print   [ENTER] Verify   [SPACE] Skip   [ESC] Exit'], ...
    'HorizontalAlignment', 'center', 'FontSize', 9, ...
    'EdgeColor', 'none', 'BackgroundColor', [0.95 0.95 0.95]);

end

% Helper function
function draw_events(events, fs)

    if contains(inputname(1), 'verified')
        alpha = 1.0;
        style = '-';
    else
        alpha = 0.4;
        style = ':';
    end
    
    % Calculate faded colors for labels
    label = @(rgb) (1 - alpha) + alpha * rgb;

    common = {'LineStyle', style, 'Alpha', alpha, 'HandleVisibility', 'off'};

    % Launch Line
    xline((events.launch_idx / fs), 'b', 'Label', 'Launch', 'LabelColor', label([0 0 1]), common{:});
    % FeetUp Line
    if ~isnan(events.feetup_idx)
        xline((events.feetup_idx / fs), 'Color', [0 0.5 0] , 'Label', 'FeetUp',  'LabelColor', label([0 0.5 0]), common{:});
    end
    % Stop Line
    xline((events.stop_idx / fs), 'r', 'Label', 'Stop', 'LabelColor', label([1 0 0]), common{:}, 'LabelHorizontalAlignment', 'left');
end



function plot_angles(trial)
    % Plots 2D vs 3D steering and roll for a single trial side by side.

    steering_2d = trial.signals.steering_2d;
    roll_2d     = trial.signals.roll_2d;
    steering_3d = trial.signals.steering;
    roll_3d     = trial.signals.roll;

    n = length(steering_2d);
    t = (0:n-1) / 250;

    figure('Name', trial.trial_name, 'NumberTitle', 'off');

    subplot(2, 1, 1);
    hold on;
    plot(t, steering_2d, 'b', 'DisplayName', '2D');
    plot(t, steering_3d, 'r--', 'DisplayName', '3D');
    hold off;
    xlabel('Time (s)'); ylabel('Angle (deg)');
    title(['Steering - ', trial.trial_name]);
    legend; grid on;

    subplot(2, 1, 2);
    hold on;
    plot(t, roll_2d, 'b', 'DisplayName', '2D');
    plot(t, roll_3d, 'r--', 'DisplayName', '3D');
    hold off;
    xlabel('Time (s)'); ylabel('Angle (deg)');
    title(['Roll - ', trial.trial_name]);
    legend; grid on;
end
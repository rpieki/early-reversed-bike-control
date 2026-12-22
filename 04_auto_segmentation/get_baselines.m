function [vy_baseline, fz_baseline] = get_baselines(s_data, noise_n, percentile, fs)
    % Calculates forward velocity and ground-level foot height from trial start to get a resting baseline.
    % Participant were typically still at that time and with one leg at the ground.

    % get background noise
    vy_noise = get_noise(s_data, noise_n, "Back", 2, true, fs);
    frz_noise = get_noise(s_data, noise_n, "FR", 3);
    flz_noise = get_noise(s_data, noise_n, "FL", 3);
    fz_noise = min(frz_noise, flz_noise);

    % get baselines
    vy_baseline = calculate_baseline(vy_noise, percentile);
    fz_baseline = calculate_baseline(fz_noise, percentile);

end

function baseline = calculate_baseline(noise, percentile)
    cap = prctile(noise, percentile);
    baseline = mean(noise(noise < cap));
end

function trials_noise = get_noise(subject_data, noise_frames, marker, dim, derivative, fs)
    % Get background noise in the beginning of a trial for one marker.

    if nargin < 5
        derivative = false;
    end

    num_trials = numel(subject_data.trials);
    trials_noise = zeros(num_trials, 1);

    for t = 1:num_trials
        marker_data = subject_data.trials(t).markers;
        timeseries = get_marker(marker_data, marker, dim);
        
        if derivative
            cutoff = 6;  % Hz
            [b, a] = butter(2, cutoff / (fs/2), 'low');
            timeseries = calculate_derivative(timeseries, fs, 1, false);
            timeseries = filtfilt(b, a, timeseries);
            timeseries = max(timeseries, 0); % ignore backward motion
        end

        noise = timeseries(1:noise_frames);

        trials_noise(t) = mean(noise);
    end
end
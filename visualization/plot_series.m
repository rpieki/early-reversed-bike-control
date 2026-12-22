function plot_series(series, fs, name, type)
    % Plots a time series over time.
    
    figure('Name', name);
    
    % timepoints
    time = (0:numel(series)-1) / fs;
    
    plot(time, series);
    
    title(name, 'Interpreter', 'none');
    xlabel('Time (s)');
    ylabel(type);
    grid on;
end
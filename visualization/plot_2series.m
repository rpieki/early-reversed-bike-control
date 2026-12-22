function plot_2series(series_x, series_y, name, type_x, type_y)
    % Plots two series against each other.
    
    figure('Name', name);
    
    plot(series_x, series_y,'LineWidth', 2);
    
    title(name, 'Interpreter', 'none');
    xlabel(type_x);
    ylabel(type_y);
    grid on;
end
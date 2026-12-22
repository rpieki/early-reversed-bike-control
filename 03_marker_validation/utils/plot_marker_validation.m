function plot_marker_validation(h_fig, raw_trajectory, working_trajectory, marker, trial_name, nan_count, num_jumps, num_bad, cut_frame)
    % Plots raw vs working trajectory for one marker across all 3 dimensions.
    % working_traj updates live after each user action.

    clf(h_fig);
    n      = min(size(raw_trajectory,1), size(working_trajectory,1));
    max_n  = max(size(raw_trajectory,1), size(working_trajectory,1));
    frames = (1:n)';

    dim_labels = {'X', 'Y', 'Z'};
    color_raw  = [1.0 0.6 0.0];
    color_work = [0.2 0.5 0.9];

    nan_raw  = any(isnan(raw_trajectory(1:n,:)),     2);
    nan_work = any(isnan(working_trajectory(1:n,:)), 2);

    for d = 1:3
        ax = subplot(3, 1, d, 'Parent', h_fig);
        hold(ax, 'on'); grid(ax, 'on');
    
        shade_nan(ax, frames, nan_raw,  [0.85 0.85 0.85]);
        shade_nan(ax, frames, nan_work, [1.0  0.85 0.85]);
    
        plot(ax, frames, raw_trajectory(1:n,d),     '-', 'Color', color_raw,  'LineWidth', 1);
        plot(ax, frames, working_trajectory(1:n,d), '-', 'Color', color_work, 'LineWidth', 1.5);

        combined = [raw_trajectory(1:n, d); working_trajectory(1:n, d)];
        ymin = min(combined, [], 'omitnan');
        ymax = max(combined, [], 'omitnan');
        pad = (ymax - ymin) * 0.05;
       
        ylim(ax, [ymin-pad, ymax+pad]);  
        xlim(ax, [1 max_n]);  % only show frames with data
    
        ylabel(ax, sprintf('%s (mm)', dim_labels{d}));
        if d == 1
            legend(ax, {'raw', 'working'}, 'Location', 'best', 'FontSize', 7);
        end
        if d == 3; xlabel(ax, 'Frame'); end

        if ~isnan(cut_frame)
            xline(ax, cut_frame, 'r--', sprintf('cut: %d', cut_frame), 'LineWidth', 1.5, 'HandleVisibility', 'off');
        end
    end



    sgtitle(h_fig, ...
        sprintf('%s  |  %s  |  NaN: %d  |  jumps: %d  |  deviation: %d frames', ...
        trial_name, marker, nan_count, num_jumps, num_bad), ...
        'Interpreter', 'none', 'FontSize', 11, 'FontWeight', 'bold');

    annotation(h_fig, 'textbox', [0 0 1 0.03], ...
        'String', '[r] reconstructed  [w] raw  [i] interpolate  [e] fill ends  [f] fill with raw  [c] cut  [n] set NaN  [o] cursor on  [p] cursor off  [h] info  [ENTER] accept  [x] invalid  [SPACE] skip  [ESC] exit', ...
        'HorizontalAlignment', 'center', 'FontSize', 9, ...
        'EdgeColor', 'none', 'BackgroundColor', [0.95 0.95 0.95]);

    drawnow;
end


function shade_nan(ax, frames, mask, color)
    if ~any(mask); return; end
    starts = find(diff([0; mask]) ==  1);
    ends   = find(diff([mask; 0]) == -1);
    yl = ylim(ax);
    for i = 1:numel(starts)
        x = [frames(starts(i))-0.5, frames(ends(i))+0.5, ...
             frames(ends(i))+0.5,   frames(starts(i))-0.5];
        y = [yl(1), yl(1), yl(2), yl(2)];
        fill(ax, x, y, color, 'EdgeColor', 'none', 'FaceAlpha', 0.5, ...
            'HandleVisibility', 'off');
    end
end
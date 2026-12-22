function y_distance = calculate_distance(trial, final)
    % Calculates distance using the bike's back marker.
    % Final equals true gives a number, otherwise it is the distance at each frame.

    if nargin < 2 || isempty(final)
        final = true;
    end
    
    marker_data = trial.markers;

    back = get_marker(marker_data, "Back", 2);

    if final
        y_distance = max(back) - back(1);
    else
        y_distance = back - back(1);
    end
end
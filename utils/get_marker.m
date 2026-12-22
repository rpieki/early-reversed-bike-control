function marker_series = get_marker(marker_input, marker_name, dimension)
    % Get marker time series from marker_data of a trial or directly form a trial.

    % Checks if a trial or marker structs is given.
    if isfield(marker_input, 'markers')
        marker_data = marker_input.markers;
    else
        marker_data = marker_input;
    end 

    if strcmp(marker_name, "FR") && isfield(marker_data, 'RTOE')
        marker_name = "RTOE";
    elseif strcmp(marker_name, "FL") && isfield(marker_data, 'LTOE')
        marker_name = "LTOE";
    end

    marker_series = marker_data.(marker_name)(:, dimension);    
end
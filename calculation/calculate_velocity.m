function velocity = calculate_velocity(trial, dim, marker_name)
    % Calculates the velocity for each frame using a specified marker. Default is from the bike's back marker.
    % Specify the dimension for planar (e.g. dim=1:2) or vector velocity (dim=1:3).

    if nargin < 2 || isempty(dim)
        dim = 2;
    end

    if nargin < 3 || isempty(marker_name)
        marker_name = "Back";
    end
   
    marker_data = trial.markers;
    fs          = trial.sampling_frequency;
        
    % get X, Y and Z coordinates for markers
    marker   = get_marker(marker_data, marker_name, dim);
    velocity = calculate_derivative(marker, fs, 1, true);

    if numel(dim) > 1
       velocity = vecnorm(velocity, 2, 2);
    end
end



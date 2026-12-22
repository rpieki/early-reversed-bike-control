function steering = get_steering(trial, dim)
    % Get precomputed steering angle series for a trial. 3D calculated by default or 2D alternatively.

    if nargin < 2 || isempty(dim)
        dim = 3; 
    end

    if dim == 2
        steering = trial.signals.steering_2d;
    else
        steering = trial.signals.steering;
    end
end
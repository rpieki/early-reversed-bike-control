function roll = get_roll(trial, dim)
    % Get the precomputed roll angle series for a trial. 3D calculated by default or 2D alternatively.

    if nargin < 2 || isempty(dim)
        dim = 3; 
    end

    if dim == 2
        roll = trial.signals.roll_2d;
    else
        roll = trial.signals.roll;
    end
end
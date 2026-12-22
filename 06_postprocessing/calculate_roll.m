function roll_angles = calculate_roll(trial)
    % Calculates the roll angle series for a trial as the tilt of the upward bike frame vector from the global x-z projection.
    % This simpler 2D method is an alternative to the 3D calculation and can be used as a check for it.

    marker_data = trial.markers;
    
    % get necessary 3D markers
    back = get_marker(marker_data, "Back", ':'); 
    bl   = get_marker(marker_data, "BL", ':');   
    br   = get_marker(marker_data, "BR", ':');   
    
    % virtual rear
    rear = (bl + br) / 2; 
    
    % construct upward vector
    upward = back - rear;
    
    % calculate roll angle
    roll_angles = atan2d(upward(:,1), upward(:,3));
end
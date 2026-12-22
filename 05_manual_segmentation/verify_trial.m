function [trial, user_done, should_exit, selected_line] = verify_trial(trial, fs, button, x_click, selected_line, fz_threshold, fz_feetup_n)
    % Handles user input for manual verification of trial segmentation.
    
    % Default flags
    user_done = false;
    should_exit = false;

    if isempty(button)
        button = 13; 
    end

    switch button
        case 27 % [ESC] -> Abort
            fprintf('  Stopping at trial %s\n', trial.metadata.identifier);
            should_exit = true;
            
        case 32 % [SPACE] -> Skip/Next
            fprintf('  Skipping trial %s\n', trial.metadata.identifier);
            user_done = true; 
            
        case {13, 10} % [ENTER] or [RETURN] -> Verify
            fprintf('  Verified trial %s\n', trial.metadata.identifier);
            trial.is_verified = 1;
            user_done = true;

        case {117, 85} % 'u' or 'U' -> Unverify
            fprintf('  Unverifying trial %s\n', trial.metadata.identifier);
            trial.is_verified = 0;
            
        case {114, 82} % 'r' or 'R' -> Reset to Auto
            fprintf('  Resetting lines.\n');
            trial.events_verified = trial.events_auto;
            selected_line = ''; % Clear selection 

        case 3 % [Right Click] -> Cancel selection
            fprintf('  Selection cleared.\n');
            selected_line = '';
            
        case 49 % '1' -> Select Launch
            fprintf('  Selected Launch.\n');
            selected_line = 'launch_idx';
            
        case 50 % '2' -> Select Feetup
            selected_line = 'feetup_idx';
            fprintf('  Selected FeetUp.\n');

        case 51 % '3' -> Select Stop
            fprintf('  Selected Stop.\n');
            selected_line = 'stop_idx';

        case 52 % '4' -> Search New Stop Automatically
            fprintf('  Search New Stop.\n');
            current_subject.trials = trial; 

            new_stop = detect_stop(current_subject, trial.events_verified.feetup_idx, fz_threshold);
            trial.events_verified.stop_idx = new_stop(1);

        case 112 % 'p' -> Print Event Times
            events = trial.events_verified;
            fprintf("Launch: %.2f, Feetup: %.2f, Stop: %.2f\n", ...
                events.launch_idx/fs, events.feetup_idx/fs, events.stop_idx/fs);

            d_launch = calculate_meter(trial, 1, events.launch_idx);
            d_feetup = calculate_meter(trial, 1, events.feetup_idx);
            d_stop   = calculate_meter(trial, 1, events.stop_idx);
            fprintf("Launch: %.2f, Feetup: %.2f, Stop: %.2f\n", ...
                d_launch, d_feetup, d_stop);

        case 1 % [Left Click] -> Move Line
            if ~isempty(selected_line)
                num_frames = size(trial.markers.Back, 1);
                clicked_frame = min(max(round(x_click * fs), 1), num_frames);
                trial.events_verified.(selected_line) = clicked_frame;
                
                % temporary subject struct for updating detection
                current_subject.trials = trial; 
                current_subject.fz_threshold = fz_threshold;

                % if launch changes, start and feetup must change
                if strcmp(selected_line, 'launch_idx')
                    new_feetup = detect_feetup(current_subject, clicked_frame, fz_threshold, fz_feetup_n);
                    trial.events_verified.feetup_idx = new_feetup(1);
                    current_subject.trials = trial;
                end
                
                % if feetup changes, stop must change
                if ismember(selected_line, {'launch_idx', 'feetup_idx'})
                    new_stop = detect_stop(current_subject, trial.events_verified.feetup_idx, fz_threshold);
                    trial.events_verified.stop_idx = new_stop(1);
                end
                selected_line = ''; 
            end

        otherwise

    end
end


%% Helper functions
function travel = calculate_meter(trial, f1, f2)
    % Calculates ridden distance using the Back marker.
    marker_data = trial.markers;

    % get Y coordinates for markers
    y = get_marker(marker_data, "Back", 2);

    travel = round(y(f2) - y(f1), 2);
end



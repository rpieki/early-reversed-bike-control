function marker_array = get_markers(trial, marker_names, dim)
    % Extracts specified markers from a trial and puts into an array.

    if nargin < 3
        dim = 1:3;
    end

    num_markers = numel(marker_names);
    trial_markers = trial.markers;
    fields = fieldnames(trial_markers);
    num_frames  = size(trial_markers.(fields{1}), 1);
    marker_array = zeros(num_frames, numel(dim), num_markers);

    for m = 1:num_markers
        marker_array(:, :, m) = trial_markers.(marker_names(m))(:, dim);
    end
end
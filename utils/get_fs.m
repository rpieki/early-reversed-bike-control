function fs = get_fs(data)
    % Gets sampling frequency and verifies that all trials have the same.

    all_fs = vertcat(data.trials).sampling_frequency;

    % check if sampling frequencies are the same
    fs = all_fs(1); 
    if ~isempty(all_fs) && all(all_fs == fs)
        return
    else
        error('FS:Inconsistent', 'Data contains has an inconsistent sampling rate. Cannot proceed.');
    end
end
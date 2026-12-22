function h_fig = save_plot(h_fig, protocol, plot_folder, subject_name, trial_id)
    % Saves a single trial plot.
    
    % ensure subject subfolder exists
    subject_folder = fullfile('data', 'out', protocol, plot_folder, subject_name);
    if ~exist(subject_folder, 'dir')
        mkdir(subject_folder); 
    end
    
    % export plot
    plot_path = fullfile(subject_folder, [trial_id, '.png']);
    exportgraphics(h_fig, plot_path, 'Resolution', 150);
end
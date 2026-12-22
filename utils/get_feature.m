function [subjects_features, subjects_ids] = get_feature(data, calculate_feature, varargin)
    %  Gets series or a metric from data.

    subjects_features = cell(numel(data), 1);
    subjects_ids = cell(numel(data), 1);
    
    for i = 1:numel(data)
        subject = data(i); 
        trials = subject.trials;
        if nargout > 1
            metadata = [data(i).trials.metadata];
            subjects_ids{i} = {metadata.identifier}';
        end
        
        subjects_features{i} = arrayfun(@(t) calculate_feature(t, varargin{:}), trials, 'UniformOutput', false);
    end
end

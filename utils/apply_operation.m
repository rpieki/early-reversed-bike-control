function subjects_results = apply_operation(data, operation, varargin)
    % Takes a cell array of data and applies a mathematical function.

    subjects_results = cell(numel(data), 1);
    
    for i = 1:numel(data)
        if ~isempty(data{i}) && isscalar(data{i}{1})
            % if trials contain scalars, convert to vector and apply operation once
            subjects_results{i} = operation(cell2mat(data{i}), varargin{:});
        else
            % apply operation to each individual time-series (trial have time series not scalars)
            subjects_results{i} = cellfun(@(series) operation(series, varargin{:}), data{i}, 'UniformOutput', false);
        end
    end
end
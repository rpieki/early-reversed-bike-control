function derivative = calculate_derivative(series, fs, n, take_absolute)
    % Calculates the derivative using gradient. 
    % Prevents one sample phase shift introduced by diff().
    
    % set defaults if arguments are missing
    if nargin < 3
        n = 1;
    end

    if nargin < 4
        take_absolute = false; 
    end
    
    dt = 1/fs;
    derivative = series;
    
    % apply gradient n-times
    for i = 1:n
        derivative = gradient(derivative', dt);
    end
    
    if take_absolute
        derivative = abs(derivative);
    end

    derivative = derivative';
end
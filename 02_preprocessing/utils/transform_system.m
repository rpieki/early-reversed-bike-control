function X_transformed = transform_system(X, R, t, inverse)
    % Applies coordinate system transformation.
    %   f = frames, m = markers, 3 = (x, y, z)
    %   X: [f x 3 x m],  points to transform
    %   R: [3 x 3 x f], rotation
    %   t: [f x 3]    , translation
    %   X_transformed: [f x 3 x m], transformed P

    if nargin < 4
        inverse = false;
    end

    X = reshape(X, size(X,1), 3, []);   % [f x 3 x m]
    t = reshape(t, size(t,1), 3, 1);    % [f x 3 x 1]

    if inverse
        % local -> lab: X * R' + t
        X = permute(X, [3, 2, 1]);
        X_transformed = pagemtimes(X, 'none', R, 'transpose');
        X_transformed = permute(X_transformed, [3, 2, 1]);
        X_transformed = X_transformed + t;
    else
        % lab -> local: (X - t) * R
        X = X - t;                                          % [f x 3 x m]
        % change dimension because pagemtimes is finicky
        X = permute(X, [3, 2, 1]);                          % [m x 3 x f] 
        X_transformed = pagemtimes(X, R);                   % [m x 3 x f]
        X_transformed = permute(X_transformed, [3, 2, 1]);  % [f x 3 x m]
    end
end
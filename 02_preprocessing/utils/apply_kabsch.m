function [R, t] = apply_kabsch(P, Q)
    % Applies kabsch algorithm.
    %   f = frames, m = markers, 3 = (x, y, z)
    %   P:  [f x 3 x m], source
    %   Q:  [f x 3 x m], target
    %   R:  [3 x 3 x f], rotation
    %   t:  [f x 3]    , translation

    num_frames = size(Q, 1);
    R = zeros(3, 3, num_frames);
    t = zeros(num_frames, 3);

    P_is_static = size(P, 1) == 1;

    for f = 1:num_frames
        Q_f = squeeze(Q(f, :, :))';
        
        if P_is_static
            P_f = squeeze(P(1, :, :))';
        else
            P_f = squeeze(P(f, :, :))';
        end

        [R(:,:,f), t(f,:)] = kabsch_algorithm(P_f, Q_f);
    end
end


function [R, t] = kabsch_algorithm(P, Q)
    % Find optimal rotation R and translation t between the source P and target Q.

    P_centroid = mean(P, 1);
    Q_centroid = mean(Q, 1);
    
    P_centered = P - P_centroid;
    Q_centered = Q - Q_centroid;
    
    H = P_centered' * Q_centered;
    [U, ~, V] = svd(H);
    
    R = V * U';
    
    % handle reflection case
    if det(R) < 0
        V(:, 3) = -V(:, 3);
        R = V * U';
    end
    
    t = Q_centroid - P_centroid * R';
end
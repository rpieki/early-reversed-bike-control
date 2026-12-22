function t = frames2time(frames, fs)
% Converts frames into time period.
%   frames : frames to be converted
%   fs : sampling frequency
%   -> t : converted time period in milliseconds

    t = (frames * 1000)/fs;
end
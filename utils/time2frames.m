function frames = time2frames(t, fs)
% Converts time period into frames.
%   t : time period to be converted, in milliseconds
%   fs : sampling frequency
%   -> frames : converted frames

    frames = round(t/1000 * fs);
end
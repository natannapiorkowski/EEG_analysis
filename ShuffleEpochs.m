clearvars -except; close all; clc


%% ===== CONFIGURE PATHS =====
% Determine curr_path robustly
mf = mfilename('fullpath');
if ~isempty(mf)
    curr_path = fileparts(mf);
else
    w = which('MAIN_ERP_preprocessing');
    if ~isempty(w)
        curr_path = fileparts(w);
    else
        curr_path = pwd;
    end
end
% Add only required code folders (adjust names as necessary)
addpath(fullfile(curr_path, 'gui'));
addpath(fullfile(curr_path, 'functions'));
addpath(fullfile(curr_path, 'ElectrodesLocations'));
addpath(fullfile(curr_path, 'Eventlists'));

eeglab;
close all

%% SETTINGS
channel = "B16";
maxShift_ms = 150;

%% ===== Select files =====
[EEG_files, location] = uigetfile("*.set", "MultiSelect", "on");
if ischar(EEG_files)
    EEG_files={EEG_files};
end

%%
clc


for subjectNo = 1:length(EEG_files)
    fprintf("\n\n\n")
    fprintf("============================================================\n")
    fprintf("Loading subject %d out of %d \n", subjectNo, length(EEG_files))

    % Load EEG data
    EEG = loadEEGfile(location, EEG_files{subjectNo});
    chan_num = find_channel_by_label(EEG, channel);
    data = squeeze(EEG.data(chan_num, :, :));
    numSamples = size(data, 1);
    numTrials = size(data, 2);
    time = EEG.times;
    [~, stim_sample_idx] = min(abs(time));
    maxShift = round(maxShift_ms/1000 * EEG.srate);
    % Normal average
    normal_average = mean(data, 2);

    % Add random number of nans at the beginning of each row
    % Random shift for each trial
    N = randi([-maxShift, maxShift], 1, numTrials);
    average_shift = round(mean(N));
    shuffled_data = nan(size(data));
    
    for i = 1:numTrials
        n = N(i);
    
        if n < 0                  % Shift left by abs(n)
            k = -n;
            shuffled_data(:, i) = [data(k+1:end, i); nan(k, 1)];
        elseif n > 0              % Shift right by n
            shuffled_data(:, i) = [nan(n, 1); data(1:end-n, i)];
        else
            shuffled_data(:, i) = data(:, i);
        end
    end
    shuffled_average = mean(shuffled_data, 2, 'omitnan');

    % Shift shuffled_average by average_shift
    if average_shift > 0
        shuffled_average = [nan(average_shift, 1); shuffled_average(1:end-average_shift)];
    elseif average_shift < 0
        k = -average_shift;
        shuffled_average = [shuffled_average(k+1:end); nan(k, 1)];
    end

    %% Plot!
    figure()
    hold on
    ax = gca;          
    title(sprintf("%s      channel: %s", EEG_files{subjectNo}, channel), 'Interpreter', 'none')
    ax.XAxisLocation = "origin";
    ax.YAxisLocation = "origin";

    baselineStart = max(1, stim_sample_idx - maxShift);
    baselineEnd = stim_sample_idx;
    
    normal_baseline_av = mean(normal_average(baselineStart:baselineEnd), 'omitnan');
    shuffled_baseline_av = mean(shuffled_average(baselineStart:baselineEnd), 'omitnan');


    % plot NORMAL average and baseline average
    plot(time, normal_average, 'blue', 'LineWidth', 1, 'DisplayName', 'Normal average')
    %line(ax, [min(time) + maxShift_ms, 0], [normal_baseline_av,  normal_baseline_av], ...
    %    'LineStyle', '--', 'Color', 'b', 'LineWidth', 1, ...
    %    'DisplayName', 'normal baseline mean');

    % Plot SHUFFLED average and baseline average
    plot(time, shuffled_average, "r", 'DisplayName', 'Shuffled average', 'LineWidth', 2)
    %line(ax, [min(time) + maxShift_ms, 0], [shuffled_baseline_av,  shuffled_baseline_av], ...
    %    'LineStyle', '--', 'Color', 'r', 'LineWidth', 1, ...
    %    'DisplayName', 'shuffled baseline mean');
    
    yLimits = ylim(ax);
    rectangle(ax, 'Position', [min(time), yLimits(1), maxShift_ms, diff(yLimits)], ...
        'FaceColor', 'white', 'FaceAlpha', 0.8, ...
        'EdgeColor', 'black', 'LineWidth', 1.5);
    rectangle(ax, 'Position', [max(time)-maxShift_ms, yLimits(1), ...
        maxShift_ms, diff(yLimits)], ...
        'FaceColor', 'white', 'FaceAlpha', 0.8, ...
        'EdgeColor', 'black', 'LineWidth', 1.5);
    legend    
    hold off
    
end
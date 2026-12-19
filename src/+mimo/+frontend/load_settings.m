function settings = load_settings(file)
%LOAD_SETTINGS  Front-end settings from configs/frontend.json, as a struct.
%   settings = mimo.frontend.load_settings() reads configs/frontend.json;
%   settings = mimo.frontend.load_settings(file) reads another file with the same keys.
%   Every key must be present (keys starting with _ are notes and are skipped):
%     name                  name of the settings set
%     range_window, doppler_window, angle_window    'hann' or 'rect'
%     range_nfft, doppler_nfft    FFT sizes, null for no zero padding
%     angle_nfft            angle FFT size
%     interpolate           parabolic refinement of range, speed and angle
%     coupling_correction   remove the range shift of the target's own Doppler frequency
%     remove_static         subtract the mean over loops (removes zero Doppler)
%     cfar                  'os'
%     guard, train          [range Doppler] CFAR half-widths
%     pfa                   design false-alarm probability
%     os_rank_fraction      rank of the order statistic as a fraction of the training cells
%     peak_grouping         keep only 3 x 3 local maxima
%     tdm_correction        undo the TDM motion phase before the angle FFT
%     tx2_phase_offset_rad  phase of the second transmitter removed before the angle FFT
%     min_range_m           detections closer than this are dropped
%   The struct has the same fields in camelCase (rangeWindow, angleNfft, minRangeM, ...);
%   guard and train are 1 x 2 rows.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    file {mustBeTextScalar} = fullfile(mimo.util.repo_root(), 'configs', 'frontend.json')
end
keys = {
    'name', 'name'
    'range_window', 'rangeWindow'
    'doppler_window', 'dopplerWindow'
    'angle_window', 'angleWindow'
    'range_nfft', 'rangeNfft'
    'doppler_nfft', 'dopplerNfft'
    'angle_nfft', 'angleNfft'
    'interpolate', 'interpolate'
    'coupling_correction', 'couplingCorrection'
    'remove_static', 'removeStatic'
    'cfar', 'cfar'
    'guard', 'guard'
    'train', 'train'
    'pfa', 'pfa'
    'os_rank_fraction', 'osRankFraction'
    'peak_grouping', 'peakGrouping'
    'tdm_correction', 'tdmCorrection'
    'tx2_phase_offset_rad', 'tx2PhaseOffsetRad'
    'min_range_m', 'minRangeM'
    };
j = mimo.util.read_json(file);
given = fieldnames(j);
given = given(~startsWith(given, 'x_'));
unknown = setdiff(given, keys(:, 1));
missing = setdiff(keys(:, 1), given);
if ~isempty(unknown) || ~isempty(missing)
    error('mimo:frontend:badSettings', '%s: unknown keys {%s}, missing keys {%s}', file, ...
        strjoin(unknown(:).', ', '), strjoin(missing(:).', ', '));
end
settings = struct();
for i = 1:size(keys, 1)
    settings.(keys{i, 2}) = j.(keys{i, 1});
end
settings.guard = double(settings.guard(:).');
settings.train = double(settings.train(:).');
end

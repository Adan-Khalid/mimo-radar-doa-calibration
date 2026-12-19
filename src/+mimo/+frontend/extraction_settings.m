function content = extraction_settings(radar, settings, realCfg)
%EXTRACTION_SETTINGS  Everything that decides the result of a snapshot extraction.
%   content = mimo.frontend.extraction_settings(radar, settings, realCfg) is a struct with
%   fields radar (mimo.frontend.radar_config), frontend (mimo.frontend.load_settings) and
%   extraction (the fields of configs/real.json that decide which rows an extraction
%   gives: label_speed, label_limits, moving_threshold_mps, moving_point_mps,
%   speed_tolerance_mps, gates, match_tolerance). Its hash,
%   mimo.real.settings_hash(content), is stored with every cache file; caches merge only
%   when their hashes agree.
%   Theory: docs/01_theory.md, section 1.16.
arguments
    radar struct
    settings struct
    realCfg struct
end
fields = {'label_speed', 'label_limits', 'moving_threshold_mps', 'moving_point_mps', ...
    'speed_tolerance_mps', 'gates', 'match_tolerance'};
rules = struct();
for i = 1:numel(fields)
    rules.(fields{i}) = realCfg.(fields{i});
end
content = struct('radar', radar, 'frontend', settings, 'extraction', rules);
end

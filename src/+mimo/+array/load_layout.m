function arr = load_layout(name, file)
%LOAD_LAYOUT  One named TDM-MIMO layout from configs/arrays.json.
%   arr = mimo.array.load_layout(name) reads the layout called name and returns a struct:
%     name, tx (nTx x 2), rx (nRx x 2)   positions [x z] in units of half a wavelength
%     nTx, nRx, nVirtual
%     virtual (nVirtual x 2)             every TX + RX sum, transmitter-major:
%                                        virtual antenna k = (t - 1) * nRx + r
%     txOf, rxOf (nVirtual x 1)          transmitter and receiver of each virtual antenna
%   arr = mimo.array.load_layout(name, file) reads another JSON file of the same form.
%   Theory: docs/01_theory.md, section 1.2.
arguments
    name {mustBeTextScalar}
    file {mustBeTextScalar} = fullfile(mimo.util.repo_root(), 'configs', 'arrays.json')
end
cfg = mimo.util.read_json(file);
key = char(name);
if ~isfield(cfg, key)
    names = setdiff(fieldnames(cfg), {'x_about'});
    error('mimo:array:unknownLayout', 'unknown layout ''%s'', choose from: %s', key, ...
        strjoin(names', ', '));
end
entry = cfg.(key);
arr = mimo.array.make_layout(key, entry.tx, entry.rx);
end

function b = load_bumper(name, file, varargin)
%LOAD_BUMPER  One named bumper model from configs/bumper.json, as a struct.
%   b = mimo.bumper.load_bumper() reads the bumper 'default'.
%   b = mimo.bumper.load_bumper(name) reads another one; b = mimo.bumper.load_bumper(name,
%   file) reads it from another JSON file of the same form ([] for either means the
%   default).
%   b = mimo.bumper.load_bumper(name, file, 'tiltDeg', 5, ...) replaces fields after
%   reading. Names are the struct fields below, or their JSON spellings (tilt_deg, ...).
%   Fields:
%     name              the bumper's name
%     layers            struct array (mimo.bumper.layer) from the outside of the car
%                       inwards: epsR = eps' (1 - 1j tan d), thicknessM
%     distanceM         array centre to the bumper's inner face, along the wall normal
%     tiltDeg           tilt of the wall against the array face
%     curvatureRadiusM  radius of curvature; Inf for a flat wall (JSON null, or [] given
%                       as an override, also mean flat)
%     faceReflection    reflection coefficient of the array face (complex)
%     roundTrips        number of bounces between the array face and the wall
%     freqHz, pol       frequency and polarisation ('TE' or 'TM')
%   Theory: docs/01_theory.md, section 1.13.
if nargin < 1 || isempty(name)
    name = 'default';
end
if nargin < 2 || isempty(file)
    file = fullfile(mimo.util.repo_root(), 'configs', 'bumper.json');
end
if mod(numel(varargin), 2) ~= 0
    error('mimo:bumper:badOverride', 'overrides must be name-value pairs');
end
cfg = mimo.util.read_json(file);
key = char(name);
if ~isfield(cfg.bumpers, key)
    error('mimo:bumper:unknownBumper', 'unknown bumper ''%s'', choose from: %s', key, ...
        strjoin(fieldnames(cfg.bumpers)', ', '));
end
e = cfg.bumpers.(key);
b = struct();
b.name = key;
b.layers = read_layers(e.layers);
b.distanceM = field_or(e, 'distance_m', 0.011);
b.tiltDeg = field_or(e, 'tilt_deg', 0);
b.curvatureRadiusM = field_or(e, 'curvature_radius_m', []);
b.faceReflection = complex(field_or(e, 'face_reflection', -0.6));
b.roundTrips = field_or(e, 'round_trips', 2);
b.freqHz = field_or(e, 'freq_hz', 77e9);
b.pol = char(field_or(e, 'pol', 'TE'));
for i = 1:2:numel(varargin)
    f = camel_case(char(varargin{i}));
    if ~isfield(b, f) || strcmp(f, 'name')
        error('mimo:bumper:badOverride', 'no bumper field ''%s''', char(varargin{i}));
    end
    b.(f) = varargin{i + 1};
end
if isempty(b.curvatureRadiusM)
    b.curvatureRadiusM = Inf;
end
b.faceReflection = complex(double(b.faceReflection));
b.pol = char(b.pol);
end

function layers = read_layers(raw)
% JSON layers (eps_real, loss_tangent, thickness_um) to a struct array of layers.
if ~iscell(raw)
    raw = num2cell(raw);
end
layers = repmat(mimo.bumper.layer(1, 0), numel(raw), 1);
for i = 1:numel(raw)
    epsReal = raw{i}.eps_real;
    layers(i) = mimo.bumper.layer(complex(epsReal, -epsReal * raw{i}.loss_tangent), ...
        raw{i}.thickness_um * 1e-6);
end
end

function v = field_or(s, f, default)
% Field f of s, or the default when s has no such field.
if isfield(s, f)
    v = s.(f);
else
    v = default;
end
end

function s = camel_case(s)
% tilt_deg -> tiltDeg; names without underscores are kept.
parts = strsplit(s, '_');
for i = 2:numel(parts)
    if ~isempty(parts{i})
        parts{i}(1) = upper(parts{i}(1));
    end
end
s = strjoin(parts, '');
end

function res = estimate(method, X, k, varargin)
%ESTIMATE  Run one estimator chosen by name, with one calling convention for all.
%   res = mimo.doa.estimate(method, X, k, ...) runs
%     'fft'     mimo.doa.bartlett (the angle FFT)
%     'music'   mimo.doa.music
%     'esprit'  mimo.doa.esprit
%     'iaa'     mimo.doa.iaa
%     'sbl'     mimo.doa.sbl
%     'ml'      mimo.doa.ml (one or two sources)
%   on the snapshots X (antennas x snapshots) for k sources and passes the name-value
%   options on. MUSIC and ESPRIT ignore 'positions' and 'manifold', so the same call can
%   loop over mimo.doa.method_names() and 'ml'. The result is the estimator's struct (angles,
%   grid, spectrum, info).
%   Theory: docs/01_theory.md, sections 1.5 to 1.9 and 1.17.
switch char(method)
    case 'fft'
        res = mimo.doa.bartlett(X, k, varargin{:});
    case 'music'
        res = mimo.doa.music(X, k, varargin{:});
    case 'esprit'
        res = mimo.doa.esprit(X, k, varargin{:});
    case 'iaa'
        res = mimo.doa.iaa(X, k, varargin{:});
    case 'sbl'
        res = mimo.doa.sbl(X, k, varargin{:});
    case 'ml'
        res = mimo.doa.ml(X, k, varargin{:});
    otherwise
        error('mimo:doa:unknownMethod', 'unknown method ''%s'', choose from: %s', ...
            char(method), strjoin([mimo.doa.method_names(), {'ml'}], ', '));
end
end

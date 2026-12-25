function label = method_label(method)
%METHOD_LABEL  Display label of an estimator, for tables and figure legends.
%   label = mimo.doa.method_label(method) returns, for the names of mimo.doa.method_names
%   and 'ml':
%     'fft'     'Angle FFT (Bartlett)'
%     'music'   'MUSIC, FB smoothing'
%     'esprit'  'ESPRIT, FB smoothing'
%     'iaa'     'IAA'
%     'sbl'     'SBL'
%     'ml'      'Maximum likelihood'
names = [mimo.doa.method_names(), {'ml'}];
labels = {'Angle FFT (Bartlett)', 'MUSIC, FB smoothing', 'ESPRIT, FB smoothing', 'IAA', ...
    'SBL', 'Maximum likelihood'};
i = find(strcmp(names, char(method)), 1);
if isempty(i)
    error('mimo:doa:unknownMethod', 'unknown method ''%s'', choose from: %s', ...
        char(method), strjoin(names, ', '));
end
label = labels{i};
end

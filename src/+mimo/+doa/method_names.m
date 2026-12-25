function names = method_names()
%METHOD_NAMES  Names of the five estimators compared in every study, in report order.
%   names = mimo.doa.method_names() is the cell row {'fft', 'music', 'esprit', 'iaa', 'sbl'}.
%   The recordings plan fixes these five. mimo.doa.estimate also runs 'ml', the maximum
%   likelihood reference of the estimator study, which is not among them.
names = {'fft', 'music', 'esprit', 'iaa', 'sbl'};
end

function day = sequence_day(name)
%SEQUENCE_DAY  Recording day of a recording name: 2019_04_30_mlms000 -> '2019-04-30'.
%   day = mimo.frontend.sequence_day(name) errors when name is not of the form
%   YYYY_MM_DD_<letters, digits or underscores>.
arguments
    name {mustBeTextScalar}
end
tok = regexp(char(name), '^(\d{4})_(\d{2})_(\d{2})_\w+$', 'tokens', 'once');
if isempty(tok)
    error('mimo:frontend:badName', 'not a recording name: %s', char(name));
end
day = sprintf('%s-%s-%s', tok{:});
end

function T = read_table(file)
%READ_TABLE  Read a report CSV: text columns as char cells, "nan" and empty cells as NaN.
if ~isfile(file)
    error('mimo:report:noFile', 'missing file %s', file);
end
T = readtable(file, 'Delimiter', ',', 'VariableNamingRule', 'preserve', 'TextType', 'char', ...
    'TreatAsMissing', {'nan', 'NaN'});
names = T.Properties.VariableNames;
for i = 1:numel(names)
    v = T.(names{i});
    if iscell(v)
        num = str2double(v);
        blank = cellfun(@isempty, v) | strcmpi(v, 'nan');
        if all(~isnan(num) | blank)
            T.(names{i}) = num;
        end
    end
end
end

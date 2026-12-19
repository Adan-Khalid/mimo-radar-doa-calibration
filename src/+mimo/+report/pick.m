function st = pick(list, key)
%PICK  The style entry with the given key from a list in mimo.report.figure_style.
st = list(strcmp({list.key}, key));
if isempty(st)
    error('mimo:report:noStyle', 'no style for "%s"', key);
end
end

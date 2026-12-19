function txt = canonical_json(value)
%CANONICAL_JSON  JSON text of a value in one fixed form: sorted keys, no spaces.
%   txt = mimo.real.canonical_json(value) writes
%     struct (one element)      {"key":value,...} with the field names sorted by character
%                               code (uppercase before lowercase)
%     struct array, cell array  [element,...], elements in column order
%     char row, string          "text", with \ and " escaped and control characters
%                               written as \u00XX
%     logical scalar            true or false
%     whole number below 2^53   digits only, for example 6 or -3
%     other finite number       the shortest of 15, 16 or 17 significant digits ('%.15g'
%                               and so on) that reads back to the same double
%     NaN, Inf                  null
%     numeric or logical array  [element,...]; a matrix row by row, [[...],[...]]
%     empty array, empty cell   []      ('' and "" give "")
%   Row and column vectors give the same text, so a value written to JSON and read back
%   with jsondecode keeps its text. Complex values and arrays of more than two dimensions
%   are refused. mimo.real.settings_hash hashes this text.
%   Theory: docs/01_theory.md, section 1.16.
if isstruct(value)
    if isscalar(value)
        txt = encode_object(value);
    else
        txt = encode_list(num2cell(value(:)));
    end
elseif iscell(value)
    txt = encode_list(value(:));
elseif ischar(value) || isstring(value)
    txt = encode_text(value);
elseif isnumeric(value) || islogical(value)
    txt = encode_array(value);
else
    error('mimo:real:jsonType', 'cannot write a value of class %s as JSON', class(value));
end
end

function txt = encode_object(s)
keys = sort(fieldnames(s));
parts = cell(1, numel(keys));
for i = 1:numel(keys)
    parts{i} = [encode_text(keys{i}), ':', mimo.real.canonical_json(s.(keys{i}))];
end
txt = ['{', strjoin(parts, ','), '}'];
end

function txt = encode_list(c)
parts = cell(1, numel(c));
for i = 1:numel(c)
    parts{i} = mimo.real.canonical_json(c{i});
end
txt = ['[', strjoin(parts, ','), ']'];
end

function txt = encode_text(s)
if isstring(s) && ~isscalar(s)
    txt = encode_list(cellstr(s(:)));
    return
end
s = char(s);
if size(s, 1) > 1
    error('mimo:real:jsonText', 'cannot write a character matrix as JSON');
end
s = strrep(s, '\', '\\');
s = strrep(s, '"', '\"');
control = find(s < 32);
for i = numel(control):-1:1
    c = control(i);
    s = [s(1:c - 1), sprintf('\\u%04x', double(s(c))), s(c + 1:end)];
end
txt = ['"', s, '"'];
end

function txt = encode_array(x)
if ~isreal(x)
    error('mimo:real:jsonComplex', 'cannot write complex values as JSON');
end
if isempty(x)
    txt = '[]';
elseif isscalar(x)
    txt = encode_number(x);
elseif isvector(x)
    parts = arrayfun(@encode_number, x(:).', 'UniformOutput', false);
    txt = ['[', strjoin(parts, ','), ']'];
elseif ismatrix(x)
    parts = cell(1, size(x, 1));
    for r = 1:size(x, 1)
        parts{r} = encode_array(x(r, :));
    end
    txt = ['[', strjoin(parts, ','), ']'];
else
    error('mimo:real:jsonDims', 'cannot write an array of %d dimensions as JSON', ndims(x));
end
end

function txt = encode_number(v)
if islogical(v)
    txt = 'false';
    if v
        txt = 'true';
    end
    return
end
if isinteger(v)
    txt = sprintf('%d', v);
    return
end
v = double(v);
if ~isfinite(v)
    txt = 'null';
elseif v == fix(v) && abs(v) < 2^53
    txt = sprintf('%.0f', abs(v));
    if v < 0
        txt = ['-', txt];
    end
else
    for digits = 15:17
        txt = sprintf(['%.', num2str(digits), 'g'], v);
        if str2double(txt) == v
            return
        end
    end
end
end

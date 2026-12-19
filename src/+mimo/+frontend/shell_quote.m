function q = shell_quote(txt)
%SHELL_QUOTE  Text quoted as one argument of a system command.
%   q = mimo.frontend.shell_quote(txt): single quotes on Linux and macOS (the shell then
%   expands nothing, so archive patterns like 'Automotive/x/radar_raw_frame/*' reach unzip
%   as they are), double quotes on Windows.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    txt {mustBeTextScalar}
end
txt = char(txt);
if isunix
    q = ['''', strrep(txt, '''', '''\'''''), ''''];
else
    q = ['"', txt, '"'];
end
end

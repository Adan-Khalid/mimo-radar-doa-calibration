function fetch_range(url, first, last, file)
%FETCH_RANGE  Download the bytes first to last (from 0, both included) of a remote file.
%   mimo.frontend.fetch_range(url, first, last, file) asks the server for that part only,
%   writes it to file and checks its size. It uses the system curl; on Linux and macOS
%   MATLAB's own library path is kept away from it, because it breaks system tools in
%   MATLAB Online. A shared link out of its download quota answers with a web page
%   instead: the size gives it away, the page is deleted and the error
%   (mimo:frontend:download) names the reason (mimo.frontend.archive_problem). A server
%   that ignores the range and sends the whole file is stopped at the expected size.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    url (1, :) char
    first (1, 1) double
    last (1, 1) double
    file (1, :) char
end
expected = last - first + 1;
curl = 'curl';
if isunix
    curl = 'env -u LD_LIBRARY_PATH curl';
end
[status, out] = system(sprintf('%s -sSL --retry 5 --max-filesize %d -r %d-%d -o %s %s', ...
    curl, expected, first, last, mimo.frontend.shell_quote(file), ...
    mimo.frontend.shell_quote(url)));
info = dir(file);
bytes = 0;
if isscalar(info)
    bytes = info.bytes;
end
if status == 0 && bytes == expected
    return
end
reason = strtrim(out);
if bytes > 0
    page = mimo.frontend.archive_problem(file);
    if contains(page, 'page')
        reason = page;
    end
    delete(file);
end
error('mimo:frontend:download', 'got %d of %d bytes (curl status %d) %s', bytes, expected, ...
    status, reason);
end

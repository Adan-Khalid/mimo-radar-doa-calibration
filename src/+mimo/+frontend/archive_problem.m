function reason = archive_problem(file)
%ARCHIVE_PROBLEM  Why a downloaded file is not the zip archive, or '' when it may be.
%   reason = mimo.frontend.archive_problem(file) reads the first 64 KB of file. A missing or
%   empty file, or one that starts like a zip archive (a local file header: 'PK', 3, 4),
%   gives ''. Anything else gives the reason: a "quota exceeded" page (a shared download
%   link serves one when its daily quota is used up), another web page (with its title), or
%   a file that does not start like a zip archive. real_fetch deletes such a file before a
%   download continues, so an interrupted download never appends the archive to a page.
arguments
    file (1, :) char
end
reason = '';
fid = fopen(file, 'r');
if fid < 0
    return
end
head = fread(fid, 65536, '*uint8').';
fclose(fid);
signature = uint8([80, 75, 3, 4]);
n = min(4, numel(head));
if n == 0 || isequal(head(1:n), signature(1:n))
    return
end
txt = lower(char(head));
if contains(txt, 'quota exceeded') || contains(txt, 'too many users')
    reason = ['the link served a "quota exceeded" page instead of the archive: its download ', ...
        'quota is used up for now, try again later (it usually resets within a day)'];
elseif contains(txt, '<html') || contains(txt, '<!doctype')
    reason = 'the link served a web page instead of the archive';
    pageTitle = regexp(char(head), '<title>([^<]{1,120})', 'tokens', 'once');
    if ~isempty(pageTitle)
        reason = sprintf('%s (page title: %s)', reason, strtrim(pageTitle{1}));
    end
else
    reason = 'the file does not start like a zip archive';
end
end

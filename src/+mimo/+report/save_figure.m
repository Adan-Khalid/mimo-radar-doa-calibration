function file = save_figure(fig, file, dpi)
%SAVE_FIGURE  Save a figure as a PNG and check that the file is a real image.
%   mimo.report.save_figure(fig, file) saves at 150 dpi; mimo.report.save_figure(fig,
%   file, dpi) at another resolution. It tries exportgraphics, then print, then both again
%   after a short pause, and checks the file after each try (an export can leave an empty
%   file without an error). It raises an error if no try gives a readable image.
arguments
    fig
    file {mustBeTextScalar}
    dpi (1, 1) double = 150
end
file = char(file);
folder = fileparts(file);
if ~isempty(folder) && ~isfolder(folder)
    mkdir(folder);
end
tries = {'exportgraphics', 'print', 'exportgraphics after a pause', 'print after a pause'};
for i = 1:numel(tries)
    if isfile(file)
        delete(file);
    end
    try
        drawnow;
        if i >= 3
            pause(0.5);
        end
        if mod(i, 2) == 1
            exportgraphics(fig, file, 'Resolution', dpi);
        else
            print(fig, file, '-dpng', sprintf('-r%d', round(dpi)));
        end
    catch err
        fprintf('%s failed for %s: %s\n', tries{i}, short_name(file), err.message);
    end
    if mimo.report.is_image(file)
        info = dir(file);
        fprintf('saved %s (%.0f KB)\n', short_name(file), info.bytes / 1024);
        return
    end
end
error('mimo:report:emptyFigure', '%s stayed empty after %d ways of saving it', ...
    short_name(file), numel(tries));
end

function n = short_name(file)
[~, base, ext] = fileparts(file);
n = [base, ext];
end

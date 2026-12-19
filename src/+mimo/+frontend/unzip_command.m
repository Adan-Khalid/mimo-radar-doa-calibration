function cmd = unzip_command()
%UNZIP_COMMAND  The system unzip, called so that MATLAB's own libraries do not break it.
%   cmd = mimo.frontend.unzip_command() is 'env -u LD_LIBRARY_PATH unzip' on Linux and
%   macOS (MATLAB's library path breaks system tools in MATLAB Online) and 'unzip'
%   elsewhere. Used by mimo.frontend.recording_source and mimo.frontend.run_extraction.
%   Theory: docs/01_theory.md, section 1.1.
if isunix
    cmd = 'env -u LD_LIBRARY_PATH unzip';
else
    cmd = 'unzip';
end
end

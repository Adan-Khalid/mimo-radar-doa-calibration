function [listOnly, files] = list_or_run(outRoot, folder, names, varargin)
%LIST_OR_RUN  Shared part of the study contract.
%   [listOnly, files] = list_or_run(outRoot, folder, names, action) returns the absolute
%   paths of the tables a study part writes (names under outRoot/folder) and whether the
%   caller only asked for that list (action 'list').
listOnly = ~isempty(varargin) && strcmp(varargin{1}, 'list');
files = cellfun(@(n) fullfile(outRoot, folder, n), cellstr(names), 'UniformOutput', false);
end

function tf = online()
%ONLINE  True when running in MATLAB Online, where the MATLAB Drive folder is mounted.
tf = isfolder('/MATLAB Drive');
end

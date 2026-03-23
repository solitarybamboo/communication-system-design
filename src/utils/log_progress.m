function log_progress(logFilePath, message)
timestamp = string(datetime("now", "Format", "yyyy-MM-dd HH:mm:ss"));
line = sprintf("[%s] %s", char(timestamp), char(string(message)));
fprintf("%s\n", line);

if nargin < 1
    return;
end

logFilePath = string(logFilePath);
if isempty(logFilePath) || all(strlength(logFilePath) == 0)
    return;
end

logFilePath = char(logFilePath);

[parentDir, ~, ~] = fileparts(logFilePath);
if ~isempty(parentDir) && strlength(string(parentDir)) > 0 && ~exist(parentDir, "dir")
    mkdir(parentDir);
end

fid = fopen(logFilePath, "a", "n", "UTF-8");
if fid < 0
    return;
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid, "%s\n", line);
end

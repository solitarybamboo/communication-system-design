function log_progress(logFilePath, message)
timestamp = string(datetime("now", "Format", "yyyy-MM-dd HH:mm:ss"));
line = sprintf("[%s] %s", char(timestamp), char(string(message)));
fprintf("%s\n", line);

if nargin < 1 || isempty(logFilePath)
    return;
end

[parentDir, ~, ~] = fileparts(logFilePath);
if ~isempty(parentDir) && ~exist(parentDir, "dir")
    mkdir(parentDir);
end

fid = fopen(logFilePath, "a", "n", "UTF-8");
if fid < 0
    return;
end
cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid, "%s\n", line);
end

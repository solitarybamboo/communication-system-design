function write_text_file(filePath, lines)
if isstring(lines)
    lines = cellstr(lines(:));
elseif ischar(lines)
    lines = {lines};
end

fid = fopen(filePath, "w", "n", "UTF-8");
if fid < 0
    error("write_text_file:OpenFailed", "Unable to open %s", filePath);
end

cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>
for i = 1:numel(lines)
    fprintf(fid, "%s\n", lines{i});
end
end

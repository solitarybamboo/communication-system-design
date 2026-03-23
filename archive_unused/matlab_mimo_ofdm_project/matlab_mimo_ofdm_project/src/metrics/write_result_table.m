
function write_result_table(resultCell, outCsv)
rows = {};
for i = 1:numel(resultCell)
    res = resultCell{i};
    for k = 1:numel(res.snrDbList)
        rows(end+1,:) = {res.cfg.expName, res.snrDbList(k), res.ber(k), res.bler(k), res.nmse(k)}; %#ok<AGROW>
    end
end
T = cell2table(rows, 'VariableNames', {'Experiment','SNR_dB','BER','BLER','NMSE'});
writetable(T, outCsv);
end

function pilots = extract_pilots(rxGrid1, rxGrid2, pilotIdx)

pilots = zeros(2, 2, numel(pilotIdx));
pilots(1, 1, :) = rxGrid1(pilotIdx, 1);
pilots(2, 1, :) = rxGrid2(pilotIdx, 1);
pilots(1, 2, :) = rxGrid1(pilotIdx, 2);
pilots(2, 2, :) = rxGrid2(pilotIdx, 2);

end

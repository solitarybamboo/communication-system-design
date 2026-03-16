function sym_hat = alamouti_decode_2rx_awgn(r1, r2)

r1 = r1(:);
r2 = r2(:);
n = length(r1);

sym_hat = zeros(n, 1);

for k = 1:2:n
    y1_1 = r1(k);
    y1_2 = r1(k+1);

    y2_1 = r2(k);
    y2_2 = r2(k+1);

    s1_hat = (y1_1 + conj(y1_2) + y2_1 + conj(y2_2)) / 4;
    s2_hat = (y1_1 - conj(y1_2) + y2_1 - conj(y2_2)) / 4;

    sym_hat(k)   = s1_hat;
    sym_hat(k+1) = s2_hat;
end

end
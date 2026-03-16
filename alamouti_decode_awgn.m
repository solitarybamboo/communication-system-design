function sym_hat = alamouti_decode_awgn(r)

r = r(:);
n = length(r);
sym_hat = zeros(n, 1);

for k = 1:2:n
    r1 = r(k);
    r2 = r(k+1);

    s1_hat = (r1 + conj(r2)) / 2;
    s2_hat = (r1 - conj(r2)) / 2;

    sym_hat(k)   = s1_hat;
    sym_hat(k+1) = s2_hat;
end

end
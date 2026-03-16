function [tx1, tx2] = alamouti_encode(sym)
% 输入 sym 为列向量，长度为偶数

sym = sym(:);
n = length(sym);

tx1 = zeros(n, 1);
tx2 = zeros(n, 1);

for k = 1:2:n
    s1 = sym(k);
    s2 = sym(k+1);

    tx1(k)   = s1;
    tx2(k)   = s2;

    tx1(k+1) = -conj(s2);
    tx2(k+1) = conj(s1);
end

end
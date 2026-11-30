function seq = random_sequence(num_symbols, M)

if nargin < 2
    M = 256;
end
seq = floor(M * rand(1, num_symbols));

end

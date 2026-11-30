function bits = decimal_to_binary(seq, k)


if nargin < 2
    k = 8;
end

seq     = seq(:);                        
weights = 2.^(k-1:-1:0);                 

bitmat = mod(floor(seq ./ weights), 2);

bits = reshape(bitmat.', 1, []);

end

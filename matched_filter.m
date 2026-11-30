function [r0, S] = matched_filter(r, fs, Rb, te)

Tb    = 1/Rb;
shape = size(te);
te    = te(:);

W   = floor(2*Tb*fs) + 2;                   
m   = ceil((te - Tb)*fs) + (0:W-1);         
tau = te - m/fs;                            
h   = cos(pi*tau/(2*Tb)) .* (abs(tau) < Tb & m >= 0 & m < numel(r));
m   = min(max(m, 0), numel(r) - 1);         

S  = sum(h.^2, 2);
r0 = sum(h .* r(m + 1), 2) ./ S;

r0 = reshape(r0, shape);
S  = reshape(S, shape);

end

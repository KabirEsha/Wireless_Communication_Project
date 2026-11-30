function [bits_hat, z] = binary_detection(r0, VT)

if nargin < 2
    VT = 0;
end

n   = 0:numel(r0)-1;                    
rot = [-1j, -1, 1j, 1];                 
z   = real(reshape(r0, 1, []) .* rot(mod(n, 4) + 1));

bits_hat = double(z > VT);              

end

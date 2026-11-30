function [s, t, tx] = gmsk_modulator(bits, Rb, fs, A, BT)
bits = reshape(bits, 1, []);
N    = numel(bits);
d = 2*bits - 1;
a = d .* [1, d(1:end-1)];

OS  = 16;                                
nrz = repelem([a, 0, 0], OS);           

g  = gaussian_filter(BT, OS);
Lg = (numel(g) - 1) / 2;                 
f  = conv(nrz, g);                       
tf = ((0:numel(f)-1) - Lg) / (OS*Rb);   


phi_f = (pi/2)/OS * [0, cumsum(f(1:end-1))];

t   = (0 : floor((N+1)*fs/Rb)) / fs;
phi = interp1(tf, phi_f, t);
s   = A * exp(1j*phi);

if nargout > 2
    tx = struct('d', d, 'a', a, 'tf', tf, 'f', f, 'phi_f', phi_f, ...
                'nrz', nrz, 'tnrz', (0:numel(nrz)-1) / (OS*Rb), 'phi', phi);
end

end

function Pb = gmsk_ber_theory(EbN0_dB, u, g)

if nargin < 2
    u = 1;
end
if nargin < 3
    g = ones(size(u));
end

EbN0 = 10.^(EbN0_dB/10);
u    = u(:);
g    = g(:);

Pb = zeros(size(EbN0));
for i = 1:numel(EbN0)
    Pb(i) = mean(qfunction(u .* sqrt(2*g*EbN0(i))));
end

end

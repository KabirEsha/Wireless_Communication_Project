function [h, t] = gaussian_filter(BT, sps)

if isinf(BT)
    h = 1;
    t = 0;
    return
end

sigma = sqrt(log(2)) / (2*pi*BT);       
L     = ceil(4*sigma*sps);              
t     = (-L:L) / sps;                   
h     = exp(-t.^2 / (2*sigma^2));
h     = h / sum(h);                     
end

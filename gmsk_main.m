function results = gmsk_main(Rb, fs, A, Nbits, opt)
arguments
    Rb    (1,1) double {mustBePositive} = 2
    fs    (1,1) double {mustBePositive} = 12
    A     (1,1) double {mustBePositive} = 2
    Nbits (1,1) double {mustBeInteger, mustBePositive} = 100
    opt.BT         (1,1) double {mustBePositive} = 0.3
    opt.NoiseRMS   (1,1) double {mustBePositive} = 3
    opt.NumPackets (1,1) double {mustBeInteger, mustBePositive} = 10000
    opt.Plot       (1,1) logical = true
    opt.Verbose    (1,1) logical = true
    opt.Seed = 1
end

if fs < 2*Rb
    error('gmsk_main:fsTooLow', ...
          'The sampling frequency must be at least 2*Rb (2 samples per bit).');
end
if ~isempty(opt.Seed)
    rng(opt.Seed);
end

%%  Parameters 
Tb    = 1/Rb;           % bit period (s)
sps   = fs/Rb;          % samples per bit 
BT    = opt.BT;         % Gaussian filter bandwidth x bit period
sigma = opt.NoiseRMS;   % RMS noise voltage per sample 
k     = 8;              % bits per source symbol 
VT    = 0;              % threshold voltage of the comparator (V)

Ps   = A^2/2;           % power of A*cos(2*pi*fc*t + phi(t)) 
Pn   = sigma^2;         % noise power in the simulation bandwidth fs
SNR  = Ps/Pn;           % SNR at the receiver input
EbN0 = SNR*sps;         % SNR per bit: Eb/N0 = (Ps*Tb) / (Pn/fs)

%%  Simulation
pkts_per_block = max(1, floor(1e5/Nbits));
pkts_left      = opt.NumPackets;
bit_errors     = 0;
packet_errors  = 0;
num_bits       = 0;
Pb_sum         = 0;
first_block    = [];

while pkts_left > 0
    P  = min(pkts_per_block, pkts_left);   % packets in this block
    nb = P*Nbits;                          % bits in this block
    pkts_left = pkts_left - P;

    % TRANSMITTER 
    msg  = random_sequence(ceil(nb/k), 2^k);          % pre-lab (ii):  random bytes
    bits = decimal_to_binary(msg, k);                 % pre-lab (iii): binary sequence
    bits = bits(1:nb);                                % P packets of Nbits bits
    [s, t, tx] = gmsk_modulator(bits, Rb, fs, A, BT); % GMSK signal s(t)

    %  CHANNEL: r(t) = s(t) + n(t)
    n = sigma * (randn(size(s)) + 1j*randn(size(s)));
    r = s + n;

    %  RECEIVER 
    tn = (1:nb) * Tb;                                 % clock: t0 + nT, t0 = T = Tb
    [r0, S] = matched_filter(r, fs, Rb, tn);          % processing circuits, sampled
    [bits_rx, z] = binary_detection(r0, VT);          % pre-lab (v): threshold device

    %  ERROR COUNTING 
    err = reshape(bits_rx ~= bits, Nbits, P);         % one column per packet
    bit_errors    = bit_errors + nnz(err);
    packet_errors = packet_errors + nnz(any(err, 1));
    num_bits      = num_bits + nb;

    %  THEORETICAL BER (Q-function, with ISI)
    r0_clean     = matched_filter(s, fs, Rb, tn);
    [~, z_clean] = binary_detection(r0_clean, VT);
    u = z_clean .* (2*bits - 1) / A;                  % normalised eye opening per bit
    g = S / sps;                                      % matched-filter energy (~1)
    Pb_sum = Pb_sum + nb * gmsk_ber_theory(10*log10(EbN0), u, g);   % pre-lab (iv): Q-function

    if isempty(first_block)                           % keep the first block for plots
        first_block = struct('bits', bits, 'bits_rx', bits_rx, 's', s, 'r', r, ...
                             't', t, 'tx', tx, 'tn', tn, 'z', z, 'u', u, 'S', S);
    end
end

%%  Results 
BER_sim    = bit_errors / num_bits;
PER_sim    = packet_errors / opt.NumPackets;
BER_theory = Pb_sum / num_bits;
BER_noISI  = gmsk_ber_theory(10*log10(EbN0));        % ideal MSK, no ISI
PER_theory = 1 - (1 - BER_theory)^Nbits;             % if bit errors were independent

results = struct( ...
    'Rb', Rb, 'fs', fs, 'A', A, 'Nbits', Nbits, 'BT', BT, 'NoiseRMS', sigma, ...
    'SamplesPerBit', sps, 'NumPackets', opt.NumPackets, ...
    'BitErrors', bit_errors, 'PacketErrors', packet_errors, 'NumBits', num_bits, ...
    'BER_sim', BER_sim, 'BER_theory', BER_theory, 'BER_noISI', BER_noISI, ...
    'PER_sim', PER_sim, 'PER_theory', PER_theory, ...
    'SNR_dB', 10*log10(SNR), 'EbN0_dB', 10*log10(EbN0), ...
    'eye', first_block.u, 'g', first_block.S / sps);

if opt.Verbose
    fprintf('\n================= GMSK transceiver: simulation results =================\n');
    fprintf(' Bit rate, Rb              : %g bit/s\n', Rb);
    fprintf(' Sampling frequency, fs    : %g Hz  (%.2f samples per bit)\n', fs, sps);
    fprintf(' Voltage amplitude, A      : %g V\n', A);
    fprintf(' Bits per packet           : %d\n', Nbits);
    fprintf(' Gaussian filter BT        : %g\n', BT);
    fprintf(' Noise RMS voltage         : %g V\n', sigma);
    fprintf('-------------------------------------------------------------------------\n');
    fprintf(' (i)   Bit errors          : %d\n', bit_errors);
    fprintf(' (ii)  Packet errors       : %d  (out of %d packets)\n', packet_errors, opt.NumPackets);
    fprintf(' (iii) Number of bits      : %d\n', num_bits);
    fprintf(' (iv)  BER (simulated)     : %.4e\n', BER_sim);
    fprintf(' (v)   BER (theoretical)   : %.4e   (ideal MSK without ISI: %.4e)\n', BER_theory, BER_noISI);
    fprintf(' (vi)  PER (simulated)     : %.4f   (theory 1-(1-BER)^N: %.4f)\n', PER_sim, PER_theory);
    fprintf(' (vii) SNR (dB)            : %.2f dB   ->   Eb/N0 = %.2f dB\n', 10*log10(SNR), 10*log10(EbN0));
    fprintf('=========================================================================\n\n');
end

if opt.Plot
    gmsk_plots(first_block, Rb, fs, A, BT, sigma);
end

if nargout == 0
    clear results
end

end

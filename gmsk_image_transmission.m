function gmsk_image_transmission()

    clc; close all;
    
    Rb = 100e3;         % High bit rate for faster processing
    fs = 4 * Rb;        % Sampling frequency
    A = 2;              % Amplitude
    BT = 0.3;           % Gaussian filter bandwidth product
    
  
    disp('1.Image processing ...');

    img = imread('cameraman.tif'); 
  
    img = imresize(img, [64 64]); 
    
    img_bin = dec2bin(img, 8); 
    bits = img_bin' - '0';
    bits = bits(:)';
    Nbits = length(bits);
  
    disp('2. GMSK modulating and transmitting..');
    [s, ~, ~] = gmsk_modulator(bits, Rb, fs, A, BT);
    
   
    SNR_dB = 1; 
    disp(['3.noise adding (SNR = ', num2str(SNR_dB), ' dB)...']);
    
    EbN0 = 10^(SNR_dB/10);
    sps = fs/Rb;
    Pn = (A^2/2) / (EbN0 / sps);
    sigma = sqrt(Pn);
    
    n = sigma * (randn(size(s)) + 1j*randn(size(s)));
    r = s + n;
    
    
    disp('4. receiving and signal decoding...');
    tn = (1:Nbits) * (1/Rb);
    [r0, ~] = matched_filter(r, fs, Rb, tn);
    [bits_rx, ~] = binary_detection(r0, 0);
    
    err = sum(bits ~= bits_rx);
    BER = err / Nbits;
    disp(['   -> total bit: ', num2str(Nbits), ', error: ', num2str(err)]);
    disp(['   -> BER: ', num2str(BER)]);
    
   
    disp('5. recovering..');
    bits_rx_matrix = reshape(bits_rx, 8, [])';
    img_rx_dec = bin2dec(char(bits_rx_matrix + '0'));
    img_rx = reshape(img_rx_dec, size(img));
    img_rx = uint8(img_rx);
    
    figure('Name', 'GMSK Image Transmission', 'Color', 'w', 'Position', [200 250 900 450]);
    
    subplot(1,2,1);
    imshow(img);
    title('Transmitted Image (Original)', 'FontSize', 12);
    
    subplot(1,2,2);
    imshow(img_rx);
    title(['Received Image (SNR = ', num2str(SNR_dB), ' dB)', newline, 'BER = ', num2str(BER)], 'FontSize', 12);
    
    disp('simulation completed!');
end
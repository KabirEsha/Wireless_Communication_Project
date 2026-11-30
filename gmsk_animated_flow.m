function gmsk_animated_flow()
    clc; close all;
    
   
    Rb = 2;             % Bit rate (bit/s)
    fs = 24;            % Sampling frequency (Hz)
    A = 2;              % Amplitude (V)
    BT = 0.3;           % Gaussian filter bandwidth
    Nbits = 15;         % Number of bits for the animation
    
 
    msg = random_sequence(2, 256);              
    bits = decimal_to_binary(msg, 8);           
    bits = bits(1:Nbits);                       
    [s, t, tx] = gmsk_modulator(bits, Rb, fs, A, BT); 
    
    
    sigma = 0.6; 
    n = sigma * (randn(size(s)) + 1j*randn(size(s)));
    r = s + n;
 
    tn = (1:Nbits) * (1/Rb);
    [r0, ~] = matched_filter(r, fs, Rb, tn);
    [bits_rx, z] = binary_detection(r0, 0);
    
 
    selF = tx.tf >= 0 & tx.tf <= (Nbits/Rb);
    tf_anim = tx.tf(selF);
    
    bit_time = (0:Nbits)*(1/Rb);
    f_anim = tx.f(selF);
    I_anim = A * cos(tx.phi_f(selF));
    Q_anim = A * sin(tx.phi_f(selF));
 
    r_interp = interp1(t, r, tf_anim, 'linear', 'extrap'); 
    
    
    fig = figure('Name', 'GMSK Animated Data Flow', 'Color', 'w', 'Position', [100 50 1000 800]);
    
    subplot(4,1,1);
    stairs(bit_time, [bits bits(end)], 'Color', [0.9 0.9 0.9], 'LineWidth', 1); hold on;
    hBits = plot(nan, nan, 'b', 'LineWidth', 2.5);
    ylim([-0.3 1.3]); xlim([0 Nbits/Rb]);
    title('1. Input Data Bits'); ylabel('Bit'); grid on;
    
    
    subplot(4,1,2);
    plot(tf_anim, f_anim, 'Color', [0.9 0.9 0.9], 'LineWidth', 1); hold on;
    hGauss = plot(nan, nan, 'r', 'LineWidth', 2.5);
    ylim([-1.5 1.5]); xlim([0 Nbits/Rb]);
    title('2. Gaussian Filtered Frequency Pulses (ISI added)'); ylabel('Amplitude'); grid on;
    
    
    subplot(4,1,3);
    plot(tf_anim, I_anim, 'Color', [0.8 0.8 1], 'LineWidth', 1); hold on;
    plot(tf_anim, Q_anim, 'Color', [1 0.8 0.8], 'LineWidth', 1);
    hI = plot(nan, nan, 'b', 'LineWidth', 2);
    hQ = plot(nan, nan, 'r', 'LineWidth', 2);
    ylim([-2.5 2.5]); xlim([0 Nbits/Rb]);
    title('3. Transmitted Signal (I and Q branches)'); ylabel('Voltage');
    legend('I(t)', 'Q(t)', 'Location', 'eastoutside'); grid on;
    
    subplot(4,1,4);
    hRx = plot(nan, nan, 'Color', [0.6 0.6 0.6], 'LineWidth', 1.2); hold on;
    yline(0, 'k--', 'Threshold (0V)', 'LabelHorizontalAlignment', 'left');
    hStem = stem(nan, nan, 'k', 'filled', 'LineWidth', 2, 'MarkerSize', 8);
    ylim([-3.5 3.5]); xlim([0 Nbits/Rb]);
    title('4. Received Noisy Signal & Bit Detection (z > 0 = Bit 1)'); 
    ylabel('Voltage'); xlabel('Time (s)'); grid on;
    
   
    speed = 2; 
    
    for k = 1:speed:length(tf_anim)
        t_curr = tf_anim(1:k);
        
        bits_interp = interp1(bit_time(1:end-1), bits, t_curr, 'previous', 'extrap');
        set(hBits, 'XData', t_curr, 'YData', bits_interp);
        
        set(hGauss, 'XData', t_curr, 'YData', f_anim(1:k));
        
       
        set(hI, 'XData', t_curr, 'YData', I_anim(1:k));
        set(hQ, 'XData', t_curr, 'YData', Q_anim(1:k));
        
        set(hRx, 'XData', t_curr, 'YData', real(r_interp(1:k)));
        
        det_idx = tn <= t_curr(end);
        if any(det_idx)
            set(hStem, 'XData', tn(det_idx), 'YData', z(det_idx));
        end
        
        drawnow; 
        pause(0.01); 
    end
end
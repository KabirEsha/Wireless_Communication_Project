function gmsk_plots(B, Rb, fs, A, BT, sigma)

Tb    = 1/Rb;
tx    = B.tx;
nshow = min(16, numel(B.bits));             % bits shown in the time plots
Tend  = (nshow + 1) * Tb;
blue  = [0 0.447 0.741];
red   = [0.850 0.325 0.098];
grey  = [0.65 0.65 0.65];

selN = tx.tnrz <= Tend;                     % fine-grid points inside the window
selF = tx.tf >= 0 & tx.tf <= Tend;
selS = B.t <= Tend;                         % samples inside the window
I_tx = A * cos(tx.phi_f(selF));
Q_tx = A * sin(tx.phi_f(selF));

%%  Figure 1: transmitter 
figure('Name', 'GMSK transmitter', 'Color', 'w', 'Position', [60 60 950 900]);
tl = tiledlayout(5, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, sprintf('GMSK transmitter   (R_b = %g bit/s,  f_s = %g Hz,  A = %g V,  BT = %g)', ...
      Rb, fs, A, BT));

ax(1) = nexttile;
stairs((0:nshow)*Tb, B.bits([1:nshow nshow]), 'LineWidth', 1.5, 'Color', blue);
text(((0:nshow-1) + 0.5)*Tb, 1.25*ones(1, nshow), string(B.bits(1:nshow)), ...
     'HorizontalAlignment', 'center');
ylim([-0.3 1.5]);  yticks([0 1]);  ylabel('bit');
title('Binary sequence from the random source');

ax(2) = nexttile;
plot(tx.tnrz(selN), tx.nrz(selN), 'Color', grey, 'LineWidth', 1.2);  hold on;
plot(tx.tf(selF), tx.f(selF), 'Color', blue, 'LineWidth', 1.5);
ylim([-1.4 1.4]);  ylabel('\Deltaf / (R_b/4)');
legend('NRZ a(t), differentially encoded', 'after the Gaussian filter', 'Location', 'eastoutside');
title('Frequency pulses: the Gaussian filter spreads every bit over about 3 bit periods (ISI)');

ax(3) = nexttile;
plot(tx.tf(selF), tx.phi_f(selF)/(pi/2), 'Color', blue, 'LineWidth', 1.5);
grid on;  ylabel('\phi(t) / (\pi/2)');
title('Phase \phi(t): continuous, changes by up to \pm\pi/2 per bit');

ax(4) = nexttile;
plot(tx.tf(selF), I_tx, 'Color', blue, 'LineWidth', 1.2);  hold on;
plot(tx.tf(selF), Q_tx, 'Color', red, 'LineWidth', 1.2);
plot(B.t(selS), real(B.s(selS)), 'o', 'Color', blue, 'MarkerSize', 4);
plot(B.t(selS), imag(B.s(selS)), 's', 'Color', red, 'MarkerSize', 4);
ylim(1.3*[-A A]);  ylabel('V');
legend('I(t) = A cos\phi', 'Q(t) = A sin\phi', 'I samples', 'Q samples', 'Location', 'eastoutside');
title(sprintf('Complex envelope s(t) = I(t) + jQ(t), sampled at f_s = %g Hz (%.2f samples/bit)', ...
      fs, fs/Rb));

ax(5) = nexttile;
fc  = Rb;                                   % low carrier, only so the cycles are visible
tp  = linspace(0, Tend, 60*(nshow + 1));
php = interp1(tx.tf, tx.phi_f, tp);
plot(tp, A*cos(2*pi*fc*tp + php), 'Color', blue);
ylim(1.3*[-A A]);  ylabel('V');  xlabel('time (s)');
title(sprintf('Transmitted RF signal A cos(2\\pi f_c t + \\phi(t)): constant envelope (illustration, f_c = %g Hz)', fc));
linkaxes(ax, 'x');  xlim([0 Tend]);

%%  Figure 2: channel and receiver
figure('Name', 'GMSK channel and receiver', 'Color', 'w', 'Position', [100 60 950 850]);
tl = tiledlayout(4, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, sprintf('Channel (AWGN, noise RMS = %g V) and coherent receiver', sigma));

bx(1) = nexttile;
plot(B.t(selS), real(B.r(selS)), '.-', 'Color', grey, 'MarkerSize', 10);  hold on;
plot(tx.tf(selF), I_tx, 'Color', blue, 'LineWidth', 1.5);
ylabel('I branch (V)');
legend('received r(t) = s(t) + n(t)', 'transmitted s(t)', 'Location', 'eastoutside');
title('Received signal, in-phase branch');

bx(2) = nexttile;
plot(B.t(selS), imag(B.r(selS)), '.-', 'Color', grey, 'MarkerSize', 10);  hold on;
plot(tx.tf(selF), Q_tx, 'Color', red, 'LineWidth', 1.5);
ylabel('Q branch (V)');
legend('received r(t) = s(t) + n(t)', 'transmitted s(t)', 'Location', 'eastoutside');
title('Received signal, quadrature branch');

bx(3) = nexttile;
tfine = linspace(0, Tend, 40*(nshow + 1));
r0f   = matched_filter(B.r, fs, Rb, tfine);
r0n   = matched_filter(B.r, fs, Rb, B.tn(1:nshow));
useQ  = mod(0:nshow-1, 2) == 0;             % bits 0, 2, 4, ... are on the Q branch
plot(tfine, real(r0f), 'Color', blue, 'LineWidth', 1.2);  hold on;
plot(tfine, imag(r0f), 'Color', red, 'LineWidth', 1.2);
plot(B.tn(~useQ), real(r0n(~useQ)), 'o', 'Color', blue, 'MarkerFaceColor', blue);
plot(B.tn(useQ), imag(r0n(useQ)), 'o', 'Color', red, 'MarkerFaceColor', red);
ylabel('r_0(t) (V)');
legend('I output', 'Q output', 'sampled (I)', 'sampled (Q)', 'Location', 'eastoutside');
title('Processing circuits: matched-filter outputs, sampled alternately on I and Q at t_0 + nT');

bx(4) = nexttile;
zsh  = B.z(1:nshow);
errs = B.bits_rx(1:nshow) ~= B.bits(1:nshow);
ymax = 1.8*max(abs(zsh));
stem(B.tn(1:nshow), zsh, 'filled', 'Color', blue);  hold on;
yline(0, '--k', 'V_T = 0');
plot(B.tn(errs), zsh(errs), 'x', 'Color', red, 'MarkerSize', 14, 'LineWidth', 2);
text(B.tn(1:nshow), zsh + sign(zsh + (zsh == 0))*0.18*ymax, string(B.bits_rx(1:nshow)), ...
     'HorizontalAlignment', 'center', 'FontWeight', 'bold');
ylim(ymax*[-1 1]);  ylabel('z (V)');  xlabel('time (s)');
title(sprintf('Threshold device: detected bits (%d of the %d bits shown in error, red x)', ...
      nnz(errs), nshow));
linkaxes(bx, 'x');  xlim([0 Tend]);

%% Figure 3: eye diagrams and detector statistics 
figure('Name', 'GMSK eye diagram and decision statistics', 'Color', 'w', 'Position', [140 100 1150 420]);
tl = tiledlayout(1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Detector input z = Re\{r_0(t)(-j)^{n+1}\} around the sampling instants');

neye = min(300, numel(B.bits));
tau  = linspace(-Tb, Tb, 41);               % time relative to each sampling instant
te   = B.tn(1:neye).' + tau;                % one row per bit
rot  = [-1j, -1, 1j, 1];
R    = rot(mod(0:neye-1, 4) + 1).';        % (-j)^(n+1), one per row
zc   = real(reshape(matched_filter(B.s, fs, Rb, te), size(te)) .* R);
zn   = real(reshape(matched_filter(B.r, fs, Rb, te), size(te)) .* R);

nexttile;
plot(tau/Tb, zc.', 'Color', [blue 0.15]);
xline(0, '--k');  grid on;
xlabel('t / T_b  (0 = sampling instant)');  ylabel('V');
title('Eye diagram without noise (ISI only)');

nexttile;
plot(tau/Tb, zn.', 'Color', [blue 0.15]);
xline(0, '--k');  grid on;
xlabel('t / T_b  (0 = sampling instant)');  ylabel('V');
title('Eye diagram with noise');

nexttile;
histogram(B.z(B.bits == 1), 60, 'Normalization', 'pdf', 'FaceColor', blue, 'EdgeColor', 'none');  hold on;
histogram(B.z(B.bits == 0), 60, 'Normalization', 'pdf', 'FaceColor', red, 'EdgeColor', 'none');
s0 = sigma ./ sqrt(B.S);                    % RMS noise at the detector, per bit
zz = linspace(min(B.z), max(B.z), 400);
for b = [1 0]
    idx = find(B.bits == b, 2000);          % theoretical pdf: Gaussian noise around each ISI level
    mu  = (2*b - 1) * A * B.u(idx).';
    pdf = mean(exp(-(zz - mu).^2 ./ (2*s0(idx).'.^2)) ./ (sqrt(2*pi)*s0(idx).'), 1);
    plot(zz, pdf, 'k', 'LineWidth', 1.5);
end
xline(0, '--k', 'V_T');
xlabel('z = r_0(t_0 + nT) (V)');  ylabel('pdf');
legend('bit 1 sent', 'bit 0 sent', 'theory', 'Location', 'northoutside', 'Orientation', 'horizontal');
title('Distribution of the detector input');

end

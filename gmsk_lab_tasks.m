clear;  close all;  clc;
format shortG

%%  Settings 
% Baseline values of the main specifications
Rb0    = 2;         % bit rate (bit/s)
fs0    = 12;        % sampling frequency (Hz)
A0     = 2;         % voltage amplitude (V)
Nbits0 = 100;       % number of bits in a packet

% Values investigated in instruction (b)
A_list  = [2 3 4 5];        % (i)   voltage amplitude (V)
fs_list = [12 16 20 24];    % (ii)  sampling frequency (Hz)
Rb_list = [2 3 4 5];        % (iii) bit rate (bit/s)

% Other settings of gmsk_main (kept the same for every run)
opts = {'BT', 0.3, 'NoiseRMS', 3, 'NumPackets', 10000, 'Plot', false};

outdir = fullfile(fileparts(mfilename('fullpath')), 'results');
if ~exist(outdir, 'dir')
    mkdir(outdir);
end

%% (a) Baseline simulation
fprintf('INSTRUCTION (a): baseline simulation\n');
base = gmsk_main(Rb0, fs0, A0, Nbits0, opts{:}, 'Verbose', true);

Ta = results_table(base, 'Baseline', 1);
Ta.Baseline = [];                           % single row: no parameter column needed
disp(Ta);
writetable(Ta, fullfile(outdir, 'table_a_baseline.csv'));

%%  (b) Varying the parameters 
fprintf('\nINSTRUCTION (b)(i): voltage amplitude = %s V\n', mat2str(A_list));
resA = run_sweep(@(A) gmsk_main(Rb0, fs0, A, Nbits0, opts{:}, 'Verbose', false), A_list);
TA   = results_table(resA, 'A_V', A_list);
disp(TA);

fprintf('\nINSTRUCTION (b)(ii): sampling frequency = %s Hz\n', mat2str(fs_list));
resFs = run_sweep(@(fs) gmsk_main(Rb0, fs, A0, Nbits0, opts{:}, 'Verbose', false), fs_list);
TFs   = results_table(resFs, 'fs_Hz', fs_list);
disp(TFs);

fprintf('\nINSTRUCTION (b)(iii): bit rate = %s bit/s\n', mat2str(Rb_list));
resRb = run_sweep(@(Rb) gmsk_main(Rb, fs0, A0, Nbits0, opts{:}, 'Verbose', false), Rb_list);
TRb   = results_table(resRb, 'Rb_bps', Rb_list);
disp(TRb);

writetable(TA,  fullfile(outdir, 'table_b1_amplitude.csv'));
writetable(TFs, fullfile(outdir, 'table_b2_sampling_frequency.csv'));
writetable(TRb, fullfile(outdir, 'table_b3_bit_rate.csv'));

%%  (c)(i) BER against each parameter 
sweeps = struct( ...
    'res',   {resA, resFs, resRb}, ...
    'x',     {A_list, fs_list, Rb_list}, ...
    'xname', {'Voltage amplitude, A (V)', 'Sampling frequency, f_s (Hz)', 'Bit rate, R_b (bit/s)'}, ...
    'label', {'A = %g V', 'f_s = %g Hz', 'R_b = %g bit/s'}, ...
    'title', {'(i) Varying the voltage amplitude', '(ii) Varying the sampling frequency', ...
              '(iii) Varying the bit rate'});

cols = [0 0.447 0.741; 0.850 0.325 0.098; 0.466 0.674 0.188];   % blue, orange, green

fig1 = figure('Name', 'BER against the varied parameters', 'Color', 'w', 'Position', [60 80 1250 420]);
tl = tiledlayout(1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, sprintf('GMSK (BT = %g): BER against each varied parameter  (baseline R_b = %g bit/s, f_s = %g Hz, A = %g V)', ...
      base.BT, Rb0, fs0, A0));
for i = 1:3
    nexttile;
    res = sweeps(i).res;
    semilogy(sweeps(i).x, [res.BER_sim], 'o-', 'Color', cols(1,:), 'MarkerFaceColor', cols(1,:), ...
             'LineWidth', 1.5, 'MarkerSize', 8);
    hold on;
    semilogy(sweeps(i).x, [res.BER_theory], 's--', 'Color', cols(2,:), 'LineWidth', 1.2, 'MarkerSize', 9);
    grid on;
    xticks(sweeps(i).x);
    xlabel(sweeps(i).xname);  ylabel('BER');
    title(sweeps(i).title);
    legend('simulated', 'theoretical', 'Location', 'best');
end
save_figure(fig1, fullfile(outdir, 'fig_c1_BER_vs_parameters.png'));

%%  (c)(ii) BER against SNR (dB) 
% Continuous theoretical curves: ideal MSK (no ISI) and GMSK including the ISI
% of the Gaussian filter (from the baseline run).
all_res  = [resA, resFs, resRb];
EbN0_all = [all_res.EbN0_dB];
grid_dB  = linspace(floor(min(EbN0_all)) - 1, ceil(max(EbN0_all)) + 1, 200);
Pb_gmsk  = gmsk_ber_theory(grid_dB, base.eye, base.g);
Pb_msk   = gmsk_ber_theory(grid_dB);

fig2 = figure('Name', 'BER against SNR', 'Color', 'w', 'Position', [80 60 1100 800]);
tl = tiledlayout(2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, sprintf('GMSK (BT = %g): BER against SNR per bit (E_b/N_0 = SNR + 10log_{10}(f_s/R_b))', base.BT));
markers = {'o', 's', '^'};
for i = 1:3
    nexttile;
    res = sweeps(i).res;
    semilogy(grid_dB, Pb_gmsk, 'k-', 'LineWidth', 1.2);  hold on;
    semilogy(grid_dB, Pb_msk, 'k:', 'LineWidth', 1.2);
    semilogy([res.EbN0_dB], [res.BER_sim], markers{i}, 'Color', cols(i,:), ...
             'MarkerFaceColor', cols(i,:), 'MarkerSize', 9, 'LineWidth', 1.5);
    semilogy([res.EbN0_dB], [res.BER_theory], 'kx', 'MarkerSize', 12, 'LineWidth', 1.5);
    labels = arrayfun(@(v) sprintf(sweeps(i).label, v), sweeps(i).x, 'UniformOutput', false);
    above  = mod(1:numel(res), 2) == 1;     % alternate labels above/below the points
    text([res(above).EbN0_dB], [res(above).BER_sim]*1.8, labels(above), ...
         'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 8);
    text([res(~above).EbN0_dB], [res(~above).BER_sim]/1.8, labels(~above), ...
         'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'FontSize', 8);
    grid on;
    xlim(grid_dB([1 end]));  ylim([max(1e-6, 0.3*min([all_res.BER_sim])) 0.5]);
    xlabel('SNR per bit, E_b/N_0 (dB)');  ylabel('BER');
    title(sweeps(i).title);
    legend('theory: GMSK with ISI', 'theory: MSK, no ISI', 'simulated', 'theoretical (this point)', ...
           'Location', 'southwest');
end
nexttile;                                   % all sweeps together
semilogy(grid_dB, Pb_gmsk, 'k-', 'LineWidth', 1.2);  hold on;
semilogy(grid_dB, Pb_msk, 'k:', 'LineWidth', 1.2);
for i = 1:3
    semilogy([sweeps(i).res.EbN0_dB], [sweeps(i).res.BER_sim], markers{i}, 'Color', cols(i,:), ...
             'MarkerFaceColor', cols(i,:), 'MarkerSize', 9, 'LineWidth', 1.5);
end
grid on;
xlim(grid_dB([1 end]));  ylim([max(1e-6, 0.3*min([all_res.BER_sim])) 0.5]);
xlabel('SNR per bit, E_b/N_0 (dB)');  ylabel('BER');
title('All three investigations together');
legend('theory: GMSK with ISI', 'theory: MSK, no ISI', 'varying A', 'varying f_s', 'varying R_b', ...
       'Location', 'southwest');
save_figure(fig2, fullfile(outdir, 'fig_c2_BER_vs_SNR.png'));

fprintf('\nTables (CSV) and figures (PNG) saved in: %s\n', outdir);

%% Local functions 
function res = run_sweep(simulate, values)
% Run gmsk_main for every value of the swept parameter.
for i = 1:numel(values)
    res(i) = simulate(values(i)); 
    fprintf('   value %-4g : BER = %.3e (theory %.3e), PER = %.4f, SNR = %.2f dB, Eb/N0 = %.2f dB\n', ...
            values(i), res(i).BER_sim, res(i).BER_theory, res(i).PER_sim, res(i).SNR_dB, res(i).EbN0_dB);
end
end

function save_figure(fig, file)
% Save a figure as PNG, with the axes toolbars hidden so they are not captured.
ax = findall(fig, 'Type', 'axes');
for i = 1:numel(ax)
    ax(i).Toolbar.Visible = 'off';
end
drawnow;
exportgraphics(fig, file, 'Resolution', 150);
end

function T = results_table(res, pname, pvals)
% Table with the quantities asked for in instruction (a), one row per run.
T = table(pvals(:), [res.BitErrors].', [res.PacketErrors].', [res.NumBits].', ...
          [res.BER_sim].', [res.BER_theory].', [res.PER_sim].', [res.SNR_dB].', [res.EbN0_dB].', ...
          'VariableNames', {pname, 'BitErrors', 'PacketErrors', 'NumBits', ...
                            'BER_sim', 'BER_theory', 'PER_sim', 'SNR_dB', 'EbN0_dB'});
end

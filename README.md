# Lab 4 Pre-lab: GMSK version

MATLAB files for the pre-lab of **Lab 4: Performance of Wireless Digital Communication
System Corrupted by Noise**. The lab sheet uses ASK; this version uses **GMSK
(Gaussian Minimum Shift Keying)**.

## How to run

MATLAB R2020a or newer. No toolboxes are needed.

1. `cd` into this folder in MATLAB.
2. `gmsk_main` runs the transceiver with the default specifications, prints the results
   and draws three figures (transmitter, channel and receiver, eye diagram and detector
   statistics).
3. `gmsk_main(Rb, fs, A, Nbits)` runs it with your own bit rate (bit/s), sampling
   frequency (Hz), voltage amplitude (V) and number of bits per packet.
   Optional name-value settings: `'BT'`, `'NoiseRMS'`, `'NumPackets'`, `'Plot'`,
   `'Verbose'`, `'Seed'`.
   Example: `r = gmsk_main(2, 12, 3, 100, 'Plot', false)`
4. `gmsk_lab_tasks` carries out lab instructions (a) to (c): the tables and both sets of
   BER graphs. It takes about 1 minute and saves CSV tables and PNG figures in `results/`.

## Files

| Pre-lab item | File | Purpose |
|---|---|---|
| (i) Main file | `gmsk_main.m` | Transmitter, channel and receiver; measures simulated BER/PER and theoretical BER |
| (ii) Random sequence | `random_sequence.m` | Random message bytes (0 to 255) at the transmitter |
| (iii) Binary conversion | `decimal_to_binary.m` | Bytes to serial bits, MSB first |
| (iv) Q-function | `qfunction.m`, `gmsk_ber_theory.m` | Q(x) = 0.5 erfc(x/sqrt(2)) and the theoretical BER |
| (v) Binary detection | `binary_detection.m` | Takes each bit from the I or Q branch and compares it with the threshold V_T = 0 |
| Supporting | `gmsk_modulator.m` | GMSK transmitter |
| Supporting | `gaussian_filter.m` | Gaussian pre-modulation filter (BT) |
| Supporting | `matched_filter.m` | Receiver processing circuits (coherent matched filter) |
| Supporting | `gmsk_plots.m` | Figures drawn by `gmsk_main` |
| Lab instructions | `gmsk_lab_tasks.m` | Instructions (a) to (c) |

## System model (Figure 1 of the lab sheet)

* **Transmitter:** random bytes, then bits, then differential encoding (as in GSM),
  NRZ, Gaussian low-pass filter (BT = 0.3) and an FM modulator (h = 0.5, phase changes
  by ±π/2 per bit). The output is s(t) = A·e^{jφ(t)}, the complex envelope of
  A·cos(2πf_c t + φ(t)), sampled at f_s.
* **Channel:** r(t) = s(t) + n(t), where n(t) is additive white Gaussian noise with an
  RMS voltage of 3 V per sample. The **ISI** comes from the Gaussian filter, which
  spreads every bit over about 3 bit periods.
* **Receiver:** the processing circuit is a coherent matched filter (MSK half-sine
  pulse). Its output is sampled and held at t0 + nT (t0 = T = Tb) and fed to a threshold
  device with V_T = 0.

## Assumptions to state in the report

* **Complex-baseband simulation.** A sampling frequency of 12 to 24 Hz cannot represent
  a real RF carrier, so the complex envelope is simulated, which is standard practice.
  The RF waveform is drawn only as an illustration.
* **SNR definitions.**
  SNR (dB) = 10·log10((A²/2)/σ²) is measured at the receiver input.
  Eb/N0 (dB) = SNR + 10·log10(fs/Rb) is the SNR per bit. The BER depends only on Eb/N0.
* **The noise has a fixed RMS voltage per sample (σ = 3 V).** As a result:
  * increasing A increases Eb/N0 in proportion to A²;
  * increasing fs increases Eb/N0 in proportion to fs, because the matched filter adds
    up more samples per bit;
  * increasing Rb decreases Eb/N0 in proportion to 1/Rb, because each bit is shorter.
* **Theoretical BER, including ISI.** Let u(n) be the noise-free detector voltage of bit
  n divided by A. The ISI makes it vary from bit to bit. The theoretical BER is the
  Q-function averaged over all bits:

  Pb = (1/N)·Σ Q( u(n)·√(2Eb/N0) )

  Without ISI (plain MSK) this reduces to Pb = Q(√(2Eb/N0)).
* Carrier phase and bit timing are assumed to be perfectly synchronised.
* fs/Rb does not have to be an integer. For example, fs = 12 Hz and Rb = 5 bit/s give 2.4
  samples per bit.

## Baseline result (defaults: Rb = 2 bit/s, fs = 12 Hz, A = 2 V, 100 bits/packet, 10 000 packets)

| Bit errors | Packet errors | Number of bits | BER (sim.) | BER (theory) | PER (sim.) | SNR (dB) | Eb/N0 (dB) |
|---|---|---|---|---|---|---|---|
| 56 581 | 9 974 | 1 000 000 | 5.66e-2 | 5.64e-2 | 0.997 | -6.53 | 1.25 |

The results are the same on every run because the random seed is fixed.

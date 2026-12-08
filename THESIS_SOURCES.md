# Thesis sources: quotes and where they support the design

Quotes Dirk-Jan wants to cite later, with page, and what they support. Status S = page checked.

## Rabuske and Fernandes, Charge-Sharing SAR ADCs (Springer 2017), chapter 4

| Page | Quote or equation | Supports | Status |
|---|---|---|---|
| 89 | "By definition, a DNL lower than −1 in the transfer curve of an ADC represents a nonmonotonic behavior, while a DNL equal to −1 represents a missing code. In a SAR ADC, the monotonicity is guaranteed by the architecture, preventing the DNL to present values lower than −1. Missing codes, however, are still possible." (minus signs restored: the extracted text drops them) | Why the MATLAB checks count missing codes (DNL = −1), steps 5, 7f, 8 | S |
| 89 | eq. 4.59 and 4.60: worst DNL from offset abs(V os) / (alpha V LSB); no missing codes if abs(V os) < alpha V LSB | Offset limit for binary, MATLAB 7f (simulated, matches) | S |
| 74 | eq. 4.22 to 4.24: at the largest input the residue is one LSB, Q 0 = Q TH,max − Q DAC,111..1, so V IR = 2^(B+1) C 0 V PC / C TH | Charge balance and full scale, MATLAB s3 | S |
| 98 | "Figure 4.18 plots ENOB for ADCs with resolutions between 6 and 14 bits, alpha between 0.5 and 5, 2 V of input range and an exaggerated range of comparator offset voltage of 0 to 100 mV. The plot reveals that the model is less accurate for low values of alpha and low resolutions ... For resolutions above 8 bits with alpha larger than 1, abs(delta ENOB) < 2 %. Interestingly, the ENOB achieved with (4.97) is slightly pessimistic" | The offset ENOB model (eq. 4.97) is accurate for our case (10 bit, alpha = 1) | S |
| not in Rabuske | Raising alpha above 1 gains little: not stated in the book (searched by Dirk-Jan, 25 Nov). Own derivation for the thesis: comparator LSB = V LSB alpha / (1 + alpha); offset DNL 1/alpha (eq. 4.59); CDAC kT/C (1 + alpha) / alpha^2 (eq. 4.99, 4.100); V REF and reference energy rise with alpha | Reason for alpha = 1 (decided 18 Nov) | D |

## Redundancy and weight design (found 23 Nov, abstracts only; read full text before citing)
Hotta et al. 2010 (IEEJ); Chang, Lee, Boning 2011 (GLSVLSI); IEICE Electronics Express 11(10) 2014; Ogawa et al. 2010 (IEICE); Electronics 14(10):2032, 2025. See the weight design method page: https://claude.ai/artifact/6Gu4HmfiHjnYApi2Lp8x7b

## Chen et al., JSSC 2018 (charge-sharing SAR with beamformer)

| Page | Quote or equation | Supports | Status |
|---|---|---|---|
| 3058 | "Because of the relatively low reference voltage for DAC precharging, the input common-mode of the comparator slightly decreases as the SAR conversion proceeds, which leads to a bit-dependent dynamic offset. However, since the input common-mode variation is only a small portion of the final voltage used for calibration, the resulting offset variation and dynamic error charge have a negligible impact on the linearity." | Common mode drift and bit-dependent offset; check for Zaan with alpha = 1 | S |
| 3058 | "In contrast to a voltage-domain SAR ADC, the input offset of the comparator in a charge-sharing ADC would result in a dynamic charge offset that degrades the conversion linearity" | Why the comparator offset must be calibrated (decided 23 Nov) | S |
| 3057 | Comparator core is a double-rail latch-type voltage sense amplifier [41] (Schinkel 2007); "Its first stage is sized to ensure a sufficiently low input-referred noise." | Comparator choice; Chen gives no reason against the StrongARM | S |


## Chen 2018, PhD thesis (TU Delft), chapter 5: comparator offset calibration

| Page | Quote | Supports | Status |
|---|---|---|---|
| 123 | "Figure 5.18 shows the transient response of one subarray output with the proposed background comparator offset calibration enabled. Upon initialization, the offset settling process takes about 120 ADC cycles (~ 4 µs) to converge. Without calibration, the original output offset of the tested subarray (also shown in Figure 5.18) is as about 6 LSB, which is reduced to -1 LSB after calibration." | Offset budget for the redundancy (MATLAB steps 10, 12, 18): about 6 LSB output offset before calibration, about 1 LSB after. One measured subarray, not a spread; his comparator, not ours | S |
| 118 | "by triggering one more comparison, the polarity of the offset can be detected, allowing the charge pump to adjust the bias voltage of the auxiliary input pair. ... The background calibration can be disabled by nulling the input of the extra logic stage." | The background calibration we copy (decided 23 Nov) | S |
| 118 | "the input common-mode of the comparator slightly decreases as the SAR conversion proceeds, which leads to a bit-dependent dynamic offset. However, since the input common-mode variation is only a small portion of the final voltage used for calibration, the resulting offset variation and dynamic error charge have a negligible impact on the linearity." | The calibration nulls the offset at the end-of-conversion common mode; what stays is a bit-dependent part, small in his design (to check for ours) | S |


## Memory cell mismatch tones (MATLAB steps 04 and 05)

Kurosawa, Kobayashi, Maruyama, Sugawara, Kobayashi, "Explicit analysis of channel mismatch effects in time-interleaved ADC systems", IEEE TCAS-I, vol. 48, no. 3, March 2001. Chen 2018 PhD thesis (TU Delft), chapter 4. Yu 2012 PhD thesis (TU Delft).

| Source, page | Quote | Supports | Status |
|---|---|---|---|
| Kurosawa, p. 262 | Offset mismatch "causes fixed pattern noise ... The pattern noise is almost independent of the input signal in time and frequency domains, and it is additive noise in time domain" with peaks at k fs / M | Step 05: the extra charge per cell is an additive fixed pattern at k fs / 22 | S |
| Kurosawa, p. 263 | "the pattern noise due to gain mismatch is multiplicative in time domain, which is like amplitude modulation (AM) noise" with peaks at ± f_in + k fs / M | Step 04: cell gain mismatch makes tones at f_signal ± k fs / 22 | S |
| Kurosawa, p. 266 | Eq. (5): G_k = G(1 + alpha_k), with G the average gain; Fact 2: total output power (1/8) A^2 (G1^2 + G2^2 + G3^2 + G4^2) + offsets | Step 04, step 3 of the derivation: tone power over signal power = mean of alpha_k^2 around the average gain, so sigma^2 (M - 1)/M. The differential average and the 1/N_ch over channels are our own (D) | S |
| Chen, thesis p. 93 | "Two interference tones appear at fractions of the sampling frequency (fS/8, fS/4), which dominate the noise floor and thus reduce the dynamic range. After enabling mismatch-scrambling ... these tones get eliminated from the output spectrum, at the expense of a small increase in the noise floor." Also: "the subarray outputs signals are dominated by (correlated) mismatch-related tones" | Memory mismatch tones are real on silicon; scrambling removes them; tones of different subarrays can be correlated (against the independence assumption of step 04) | S |
| Yu, thesis p. 39 | "the gain variation of the transducer elements is on the order of 4 dB. Elements with such gain variations are acceptable for producing ultrasound images with good quality. However, to ensure an overall accuracy of the ultrasound receiver, the gain variation of the receive electronics must be below the gain variations of transducer elements." | Budget gain errors against the transducer spread, not against ENOB | S |
| Yu, thesis p. 62 | "well below the sensitivity variation of the transducer elements, which is about ±2 dB based on the measurement results shown in Chapter 2 on 9 transducer elements." Same page: the LNA-TGC drives "250 fF capacitive loads, which are the input capacitances of the micro-beamformer" | One measured transducer (9 elements, his PZT prototype), not ours. 250 fF: possible origin of the C M start value (to check) | S |

## Transducer spread (Xiaoxi, PMUT engineer, personal communication, 8 Dec 2026)

Not a paper: cite as personal communication, or ask for the internal report and its page.

| Source | Quote | Used for |
|---|---|---|
| Xiaoxi, message of 8 Dec 2026 | "I found a report showing center frequency CV 1% - 2%, and transmit sensitivity 17% - 36% for different split. No receive sensitivity was found, but I suppose it should be consistent with transmit sensitivity" | Memory gain tones against the transducer clutter floor (sigma g² / N ch = -27 to -21 dB); centre frequency phase error. Status A until the report can be cited. |

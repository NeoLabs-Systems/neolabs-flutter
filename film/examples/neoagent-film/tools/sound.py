"""Score and sound design for the NeoAgent film "03:07", written in code (no samples).
Run: python3 tools/sound.py && sh tools/normalize.sh  ->  assets/audio/score.wav (48 kHz stereo).
The splash cues are in global seconds; every film cue after SHIFT is in film
seconds (global minus the 2.8 s splash)."""
import numpy as np, wave
from scipy import signal

SR = 48000
DUR = 33.0
N = int(SR * DUR)
BEAT = 60 / 84  # 84 bpm: the reach cuts every beat
rs = np.random.default_rng(7)
L = np.zeros(N); R = np.zeros(N)

def t_(d): return np.arange(int(SR * d)) / SR
SHIFT = 0.0  # film cues below are written in film seconds; the splash runs first
def place(x, at, gain=1.0, pan=0.0):
    i = int((at + SHIFT) * SR)
    if i >= N: return
    x = x[: N - i]
    L[i:i + len(x)] += x * gain * np.sqrt(0.5 * (1 - pan))
    R[i:i + len(x)] += x * gain * np.sqrt(0.5 * (1 + pan))
def lp(x, f, o=2): return signal.sosfilt(signal.butter(o, f, 'low', fs=SR, output='sos'), x)
def hp(x, f, o=2): return signal.sosfilt(signal.butter(o, f, 'high', fs=SR, output='sos'), x)
def bp(x, a, b, o=2): return signal.sosfilt(signal.butter(o, [a, b], 'band', fs=SR, output='sos'), x)
def noise(d): return rs.standard_normal(int(SR * d))
def env(d, a=0.002, k=8.0):
    t = t_(d); e = np.exp(-t * k); att = np.clip(t / a, 0, 1); return e * att
def reverb(x, d=2.2, mix=0.3):
    ir = noise(d) * np.exp(-t_(d) * 3.2); ir = lp(ir, 5000); ir /= np.sqrt((ir ** 2).sum()) * 2.5
    wet = signal.fftconvolve(x, ir)
    dry = np.zeros(len(wet)); dry[: len(x)] = x
    return dry * (1 - mix) + wet * mix

def kick(gain=1.0, dec=7):
    t = t_(0.6); f = 40 + 110 * np.exp(-t * 28); ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) * env(0.6, 0.001, dec); x = np.tanh(x * 2.2) / np.tanh(2.2)
    x[: int(SR * 0.004)] += noise(0.004) * 0.35
    return x * gain
def sub_boom(d=3.5, f0=48):
    t = t_(d); f = f0 + 30 * np.exp(-t * 6); x = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(d, 0.002, 1.3)
    return np.tanh(x * 1.6) / np.tanh(1.6)
def impact(big=1.0):
    k = kick(1.0, 4)
    n = lp(noise(1.5), 2500) * env(1.5, 0.001, 5) * 0.7
    b = sub_boom(3.0)
    x = np.zeros(int(SR * 3.0)); x[: len(k)] += k; x[: len(n)] += n; x += b * 0.9
    return reverb(x * big, 2.6, 0.25)
def hat(d=0.05, g=0.15):
    return hp(noise(d), 7000) * env(d, 0.0005, 70) * g
def tick(g=0.25, f=2400):
    t = t_(0.03); return np.sin(2 * np.pi * f * t) * env(0.03, 0.0003, 160) * g + hp(noise(0.03), 4000) * env(0.03, 0.0003, 200) * g * 0.6
def burst(d=0.12, g=0.3, f=(1500, 6000)):
    # data glitch: gated band noise
    x = bp(noise(d), *f) * env(d, 0.001, 18)
    gate = (np.sin(2 * np.pi * 140 * t_(d)) > 0).astype(float)
    return x * gate * g
def whoosh(d=0.6, up=True, g=0.5):
    x = noise(d); out = np.zeros_like(x); seg = 512
    zi = None
    for i in range(0, len(x), seg):
        k = i / len(x); fc = 300 + (5000 if up else 5000 * (1 - k)) * (k if up else 1) ; fc = min(fc, 9000)
        sos = signal.butter(2, [max(80, fc * 0.5), fc * 1.6 + 10], 'band', fs=SR, output='sos')
        if zi is None: zi = signal.sosfilt_zi(sos) * 0
        out[i:i + seg], zi = signal.sosfilt(sos, x[i:i + seg], zi=zi)
    e = np.sin(np.pi * np.clip(t_(d) / d, 0, 1)) ** 2 if not up else (t_(d) / d) ** 2.2
    return out * e * g
def riser(d=1.0, g=0.5):
    t = t_(d); f = 120 * (2 ** (t / d * 3)); tone = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * 0.15
    return (whoosh(d, True, 1.0) + lp(tone, 3000)) * (t / d) ** 2 * g
def saw(f, d):
    t = t_(d); return 2 * ((f * t) % 1) - 1
def drone(d, notes=(36.71, 55.0, 73.42), cut=320, g=0.3):
    x = sum(saw(f, d) + saw(f * 1.004, d) for f in notes)
    lfo = 0.5 + 0.5 * np.sin(2 * np.pi * 0.15 * t_(d))
    return lp(x, cut, 4) * (0.6 + 0.4 * lfo) * g
def crackle(d, g=0.3):
    # GPS-jamming interference: bit-crushed noise with a 50 Hz-ish buzz and random gating
    x = noise(d); x = np.round(x * 3) / 3
    gate = (rs.random(int(d * 60)) > 0.45).repeat(int(SR / 60) + 1)[: len(x)]
    buzz = np.sign(np.sin(2 * np.pi * 97 * t_(d))) * 0.3
    y = hp(x * gate + buzz * gate, 400) * (t_(d) / d) ** 1.2
    return lp(y, 7000) * g
def bass_line(start, end, root=73.42, g=0.25):
    # eighth-note ostinato, sidechained to the beat
    d = end - start; x = np.zeros(int(SR * d)); step = BEAT / 2
    pat = [1, 1, 1.189, 1, 1, 1.335, 1.189, 1]  # D, D, F, D, D, G, F, D
    for i in range(int(d / step)):
        n = saw(root * pat[i % 8], step) * env(step, 0.003, 9)
        j = int(i * step * SR); x[j:j + len(n)] += n[: len(x) - j]
    duck = 1 - 0.7 * np.exp(-((t_(d) % BEAT) * 14))
    return lp(x, 650, 3) * duck * g


# --- NeoAgent instruments: warmer, more intimate than NeoEOS
def epiano(f, d=1.6, g=0.12):
    t = t_(d); mod = 1.3 * np.exp(-t * 4) * np.sin(2 * np.pi * f * t)
    x = np.sin(2 * np.pi * f * t + mod) * env(d, 0.004, 2.2) * (1 + 0.15 * np.sin(2 * np.pi * 5 * t))
    return lp(x, 3500) * g
def chord_ep(fs, d=2.0, g=0.1):
    return sum(epiano(f, d, g) for f in fs)
def night(d, g=0.06):
    x = lp(noise(d), 700, 2) + 0.4 * lp(noise(d), 160, 2)
    return x * (0.8 + 0.2 * np.sin(2 * np.pi * 0.11 * t_(d))) * g
def clock_tick(g=0.06):
    d = 0.04; t = t_(d)
    return (bp(noise(d), 1800, 4200) * env(d, 0.0003, 120) + np.sin(2 * np.pi * 1150 * t) * env(d, 0.0003, 90) * 0.5) * g
def ring(g=0.22):
    # the call motif: a soft two-note trill, twice
    step = 0.055; out = np.zeros(int(SR * 0.62))
    for k in range(10):
        f = 1318.5 if k % 2 == 0 else 1046.5
        n = (np.sin(2 * np.pi * f * t_(0.16)) + 0.3 * np.sin(2 * np.pi * f * 3 * t_(0.16))) * env(0.16, 0.002, 20)
        j = int(k * step * SR); out[j:j + len(n)] += n[: len(out) - j]
    out *= np.minimum(1, np.linspace(1.4, 0.2, len(out)))
    return reverb(out * g, 1.4, 0.35)
AM9 = (55.0, 82.41, 130.81, 196.0, 246.94)
# --- NeoLabs splash 0-2.8 (global seconds): ticks ink the word, a low hit when it is
#     whole, a shimmer for the gold read, a reversed swell, then a hard stop at 2.62
#     and 0.18 s of silence before the barrage's first kick.
SPL, SPL_CUT = 2.8, 2.62
def glass(f, d=0.9, g=0.18):
    t = t_(d); x = (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 2.01 * t)) * env(d, 0.001, 6)
    return reverb(x * g, 1.6, 0.4)
sw = drone(SPL_CUT - 0.1, notes=(36.71, 55.0), cut=220, g=0.42); sw *= np.linspace(0, 1, len(sw)) ** 1.6
place(sw, 0.1)
air = lp(noise(SPL_CUT - 0.2), 1200) * np.linspace(0, 1, int(SR * (SPL_CUT - 0.2))) ** 2 * 0.12
place(air, 0.2)
for i, f in enumerate((587.3, 659.3, 784.0, 880.0, 987.8, 1174.7, 1318.5)):
    place(glass(f), 0.35 + (i + 1.83) * 0.95 / 11, pan=(i - 3) / 5)
place(kick(1.0, 5), 1.14); place(sub_boom(2.0, 44) * 0.7, 1.14)
place(reverb(lp(noise(0.3), 2500) * env(0.3, 0.001, 12) * 0.5, 2.0, 0.4), 1.14)
place(whoosh(0.75, False, 0.22), 1.15, pan=-0.35); place(whoosh(0.6, False, 0.18), 1.3, pan=0.35)
for i in range(6): place(tick(0.08, 3000), 1.55 + i * 0.035, pan=(i - 2.5) / 4)
rev = reverb(np.concatenate([kick(0.8, 6), np.zeros(int(SR * 0.2))]) + 0, 1.2, 0.8)[::-1][-int(SR * 0.72):]
place(rev * 0.7, SPL_CUT - 0.72); place(riser(0.7, 0.4), SPL_CUT - 0.7)
k = int(SPL_CUT * SR); f = int(SR * 0.004)
L[k - f:k] *= np.linspace(1, 0, f); R[k - f:k] *= np.linspace(1, 0, f); L[k:] = 0; R[k:] = 0
SHIFT = SPL

# --- Film cues (v3), in film seconds (global minus 2.8)
SEATS = (0.5, 0.807, 1.054, 1.282, 1.499, 1.707, 1.910, 2.107, 2.300)  # desk.html seat times (seed 41)
place(night(15.0, 0.07), 0)
# What 0-3.2: its own computer. E-piano arp, a click per action, soft key ticks while it types, a chime on the check
place(impact(0.5), 0, 0.6)
place(drone(3.2, notes=AM9[:4], cut=320, g=0.22), 0)
arp = (220.0, 261.63, 329.63, 392.0, 493.88, 392.0, 329.63, 261.63)
for k in range(9): place(epiano(arp[k % 8], 0.9, 0.06), k * BEAT / 2 + 0.02, pan=((k % 4) - 1.5) / 4)
for at in (0.62, 1.08, 1.46, 1.95): place(tick(0.32, 2600), at); place(kick(0.3, 14), at)
for a0, a1, n in ((0.68, 0.95, 8), (1.12, 1.34, 6), (1.5, 1.68, 5)):
    for j in range(n): place(tick(0.09, 3400 + 200 * (j % 3)), a0 + (a1 - a0) * j / max(1, n - 1), pan=0.3 * ((j % 2) * 2 - 1))
for j in range(5): place(tick(0.05, 2000), 2.0 + j * 0.07)
place(epiano(1318.5, 1.2, 0.14), 2.42); place(epiano(987.77, 1.2, 0.11), 2.49)
place(riser(0.6, 0.3), 2.6)
# Reach 3.2-6.06: four cuts, a kick each, plus the thing that arrives (whoosh, slide, pop, lamp click); riser into the mail
for i in range(4):
    place(kick(0.85), 3.2 + i * BEAT)
    place(burst(0.12, 0.16, [(700, 3000), (400, 2200), (1200, 5000), (300, 1600)][i]), 3.2 + i * BEAT + 0.01, pan=(-0.4, 0.4)[i % 2])
place(whoosh(0.25, True, 0.22), 3.2); place(tick(0.3, 3200), 3.2 + 0.3)                    # mail slides in, dot pops
place(whoosh(0.3, False, 0.2), 3.2 + BEAT); place(kick(0.25, 13), 3.2 + BEAT + 0.28)       # calendar block drops
place(epiano(1567.98, 0.5, 0.1), 3.2 + 2 * BEAT + 0.05); place(tick(0.25, 2200), 3.2 + 2 * BEAT + 0.05)  # bubble pop
place(tick(0.4, 900), 3.2 + 3 * BEAT + 0.15)                                                  # lamp switch
for k in range(8): place(hat(0.035, 0.08 if k % 2 else 0.12), 3.2 + k * BEAT / 2, pan=0.25 if k % 2 else -0.25)
place(drone(2.86, notes=(55.0, 82.41, 130.81), cut=260, g=0.24), 3.2)
place(riser(1.2, 0.34), 4.86)
# Mail 6.06-8.3: 03:07, the trigger fires: impact, chime, the time struck out, dive out
place(impact(0.8), 6.06, 0.85)
place(epiano(1318.5, 1.4, 0.16), 6.08); place(epiano(987.77, 1.4, 0.13), 6.16)
place(whoosh(0.3, True, 0.3), 6.48); place(tick(0.35, 1800), 6.51)
place(drone(2.24, notes=(55.0, 65.41, 82.41), cut=300, g=0.28), 6.06)
place(riser(0.6, 0.4), 7.7); place(whoosh(0.4, False, 0.5), 8.2)
# Memory 8.3-10.3: it remembers: a soft swell and one bright ping per fact, rising
place(drone(2.0, notes=(55.0, 110.0, 164.81, 246.94), cut=600, g=0.22) * np.linspace(0.5, 1, int(SR * 2.0)), 8.3)
place(kick(0.6, 9), 8.3)
for i, at in enumerate((0.35, 0.65, 0.95)):
    place(epiano((987.77, 1174.66, 1318.5)[i], 1.0, 0.12), 8.3 + at, pan=(-0.3, 0.3, 0)[i]); place(tick(0.2, 3000), 8.3 + at)
for k in range(4): place(hat(0.03, 0.07), 8.3 + k * BEAT, pan=0.2)
place(whoosh(0.35, False, 0.3), 10.0)
# Desk 10.3-14.7: heartbeat, a click per seat taken, the headline hit, the cursor takes 11C, tension into the call
place(drone(4.4, notes=(55.0, 65.41, 82.41), cut=300, g=0.32), 10.3)
for k in range(7):
    place(kick(0.5, 9), 10.3 + k * BEAT); place(kick(0.26, 12), 10.3 + k * BEAT + 0.17)
for k, at in enumerate(SEATS): place(tick(0.16, 2800 + 60 * k), 10.3 + at, pan=(k - 4) / 6)
place(impact(0.65), 12.65, 0.7)
place(tick(0.45, 2400), 13.75); place(kick(0.4, 14), 13.75); place(epiano(1318.5, 0.8, 0.1), 13.8)
place(riser(1.2, 0.38), 13.5)
# Call 14.7-17.4: everything stops. One short hit, then the ring twice in near silence; the approval tap
place(kick(1.0, 6), 14.7); place(lp(noise(0.2), 2800) * env(0.2, 0.001, 16) * 0.45, 14.7)
place(ring(0.42), 15.0); place(ring(0.42), 15.75)
place(tick(0.45, 2600), 16.85); place(kick(0.35, 14), 16.85)
sw2 = reverb(np.concatenate([kick(0.7, 6), np.zeros(int(SR * 0.1))]), 1.0, 0.8)[::-1][-int(SR * 0.35):]
place(sw2 * 0.6, 17.05)
# Done 17.4-21.4: the music releases; a pop per row
place(impact(0.9), 17.4, 0.85)
for k in range(6):
    place(kick(0.72), 17.4 + k * BEAT); place(hat(0.05, 0.1), 17.4 + k * BEAT + BEAT / 2)
place(bass_line(17.4, 21.4, root=110.0, g=0.22), 17.4)
place(drone(4.0, notes=AM9, cut=1000, g=0.2), 17.4)
for k in range(3): place(chord_ep((220.0, 261.63, 329.63, 493.88), 1.4, 0.05), 17.4 + k * BEAT * 2)
for i in range(3): place(kick(0.32, 14), 17.8 + i * 0.5); place(tick(0.3, 1400), 17.8 + i * 0.5); place(epiano(987.77 * (1, 1.122, 1.335)[i], 0.8, 0.08), 17.92 + i * 0.5)
# Morning 21.4-24.8: drums gone; two clock ticks, then 07:00 lands with a major chord; the message arrives with a two-note ping;
# the bubble folds into the "You" dot: a soft upward swell carries straight into the mark (no gap)
place(tick(0.35, 1500), 21.4); place(tick(0.35, 1500), 21.78)
place(chord_ep((110.0, 220.0, 277.18, 329.63, 493.88), 2.6, 0.12), 22.3)
place(epiano(1174.66, 0.9, 0.1), 22.32); place(epiano(1567.98, 0.9, 0.08), 22.4)
place(epiano(1567.98, 0.7, 0.11), 22.5); place(epiano(1975.53, 0.9, 0.09), 22.6); place(tick(0.2, 2600), 22.5)
pad = drone(4.4, notes=(55.0, 110.0, 164.81, 277.18), cut=700, g=0.16)
pad *= np.minimum(np.linspace(0.4, 1.6, len(pad)), 1)[:] * np.minimum(1, np.linspace(4.4, 0, len(pad)) / 0.8)
place(pad, 21.4)
place(whoosh(0.5, True, 0.22), 24.15); place(riser(0.7, 0.3), 24.1)
# Mark 24.8-30.2: the net grows out of "You" (a rising shimmer), pulls together (riser, accelerating kicks), the tile lands,
# the gold node chimes, the chord holds
for k, f in enumerate((440.0, 493.88, 554.37, 659.25, 739.99, 880.0, 987.77, 1108.73)):
    place(epiano(f, 0.8, 0.05 + 0.005 * k), 24.82 + k * 0.09, pan=((k % 4) - 1.5) / 3)
place(drone(1.6, notes=(110.0, 164.81, 220.0), cut=900, g=0.14) * np.linspace(0.3, 1, int(SR * 1.6)), 24.8)
place(riser(1.3, 0.75), 25.45)
for k in range(8): place(kick(0.32 + 0.06 * k, 10), 25.9 + k * BEAT / 4 * (1.6 - k * 0.07))
place(impact(1.2), 26.75)
place(epiano(1318.5, 2.0, 0.12), 26.8)
place(tick(0.3, 3000), 27.2)
chord = drone(3.4, notes=(55.0, 82.41, 110.0, 138.59, 164.81, 246.94), cut=1400, g=0.26) * np.linspace(1, 0, int(SR * 3.4)) ** 1.5
place(chord, 26.75)
place(chord_ep((220.0, 277.18, 329.63, 493.88), 3.0, 0.07), 26.75)

mix = np.stack([L, R], 1)
mix = np.tanh(mix * 1.2) / np.tanh(1.2)
mix *= 10 ** (-1.2 / 20) / np.abs(mix).max()
fade = int(SR * 0.4); mix[-fade:] *= np.linspace(1, 0, fade)[:, None]
with wave.open('assets/audio/score-raw.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((mix * 32767).astype('<i2').tobytes())
print('wrote', DUR, 's')

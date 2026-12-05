"""Score and sound design for the NeoRouter film, written in code (no samples).
Run: python3 tools/sound.py  ->  assets/audio/score.wav (48 kHz stereo).
The splash cues are in global seconds; every film cue after SHIFT is in film
seconds (global minus the 2.8 s splash)."""
import numpy as np, wave
from scipy import signal

SR = 48000
DUR = 33.2
N = int(SR * DUR)
BEAT = 60 / 120  # 120 bpm: tight and digital; one token per 16th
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

# ---------------- Film cues, in film seconds (global minus the 2.8 s splash) ----------------
S16 = BEAT / 4
def seg_(t, a, b): return min(1.0, max(0.0, (t - a) / (b - a)))
def blip(f=3200, g=0.12, d=0.04):
    t = t_(d); return np.sin(2 * np.pi * f * t) * env(d, 0.0005, 90) * g
def stutter(n=7, g=0.5):
    # the 429: one 28 ms slice of crushed noise repeated, the glitch of a rate limit
    sl = np.round(bp(noise(0.028), 400, 6000) * 2.5) / 2.5 * np.hanning(int(SR * 0.028))
    out = np.zeros(int(SR * 0.05 * n))
    for i in range(n): j = int(i * 0.05 * SR); out[j:j + len(sl)] += sl * (1 - i / (n + 2))
    return out * g
def fade(x, a=0.08, r=0.5):
    x = x.copy(); na, nr = int(SR * a), int(SR * r)
    x[:na] *= np.linspace(0, 1, na); x[-nr:] *= np.linspace(1, 0, nr) ** 1.5
    return x
def four(a, b, g=0.8):
    for k in range(int(round((b - a) / BEAT))): place(kick(g), a + k * BEAT)
# Film times: what 0-4.2 · reach 4.2-8.2 · route 8.2-17.2 · shield 17.2-20.8 · verdict 20.8-24.8 · mark 24.8-30.4
# What 0-4.2: one picture. A soft pulse, packet ticks, a tick when the best route moves, riser into the reach
for k in range(int(4.2 / BEAT)): place(kick(0.45, 10), k * BEAT)
for k in range(int((4.2 - 1.0) / S16)): place(tick(0.05, 5200 if k % 2 else 4400), 1.0 + k * S16, pan=0.3 if k % 2 else -0.3)
place(drone(4.2, notes=(41.2, 61.74), cut=300, g=0.24), 0)
place(tick(0.3, 2400), 0.6); place(kick(0.6, 9), 1.3)    # tile lands, headline
place(blip(2400, 0.2, 0.06), 2.4); place(blip(3200, 0.2, 0.06), 2.48)  # best route moves to Gemini
place(riser(0.9, 0.42), 3.3)
# Reach 4.2-8.2: four cuts, a kick and a glitch each, 16th hats, drone
for i in range(4):
    place(kick(1.0), 4.2 + i); place(burst(0.16, 0.3, [(1500, 6000), (600, 3000), (300, 2000), (2000, 8000)][i]), 4.21 + i, pan=(-0.4, 0.4)[i % 2])
for k in range(int(4.0 / S16)): place(hat(0.035, 0.09 if k % 2 else 0.15), 4.2 + k * S16, pan=0.3 if k % 2 else -0.3)
place(drone(4.0, notes=(41.2, 61.74, 82.41), cut=220, g=0.22), 4.2)
place(riser(1.0, 0.4), 7.2)
# Route 8.2-17.2: the request leaves; 429; reroute; hang; silence; the hedge answers (the drop)
place(impact(0.9), 8.2, 0.85)
four(8.2, 11.7, 0.72)
place(bass_line(8.2, 11.7, root=82.41, g=0.22), 8.2)
place(drone(3.5, notes=(41.2, 61.74, 82.41), cut=450, g=0.18), 8.2)
place(blip(2600, 0.16, 0.05), 8.7); place(tick(0.25, 2400), 9.2)       # leaves your app, passes the router
place(kick(1.0, 5), 9.7); place(stutter(), 9.7); place(sub_boom(1.0, 46) * 0.45, 9.7)   # 429
place(burst(0.3, 0.32, (2500, 9000)), 9.7, -0.3)                         # the gold glitch on the edge, the camera jolt
place(whoosh(0.4, False, 0.45), 10.2); place(tick(0.3, 3000), 10.7)   # reroute, arrives at Cerebras
# the pile-up: packets slow and stack; blips that slow down and fall in pitch
at = 10.75
for k in range(7):
    place(blip(3600 - k * 320, 0.11 - k * 0.008, 0.035), at, pan=0.25 if k % 2 else -0.25); at += 0.08 + k * 0.03
place(kick(0.9, 6), 11.7); place(burst(0.25, 0.3, (200, 3000)), 11.7)  # provider down
place(drone(1.9, notes=(36.71, 41.2, 55.0), cut=260, g=0.34), 11.7)
for k in range(4): place(kick(0.5, 9), 11.7 + k * BEAT); place(kick(0.28, 12), 11.7 + k * BEAT + 0.16)   # the no-bytes pulse
place(riser(0.6, 0.4), 13.0)
place(kick(1.0, 7), 13.6); place(lp(noise(0.2), 3000) * env(0.2, 0.001, 16) * 0.5, 13.6)   # silence
for k in range(2): place(tick(0.05, 1800), 13.95 + k * 0.25)          # the stalled dot pulses, faintly
def zap(d=0.22, f0=700, f1=7000, g=0.32):
    t = t_(d); f = f0 * (f1 / f0) ** (t / d); ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) * 0.7 + np.sign(np.sin(ph)) * 0.15) * env(d, 0.004, 6) * g
place(zap(), 14.5, 0.2); place(tick(0.25, 2600), 14.5)                 # the hedge: a bright, fast trace
place(impact(0.9), 14.75, 0.85)                                        # Gemini answers: the drop
four(14.75, 17.2, 0.8)
place(bass_line(14.75, 17.2, root=82.41, g=0.24), 14.75)
place(fade(drone(2.95, notes=(41.2, 61.74, 82.41, 98.0), cut=700, g=0.2), 0.05, 0.6), 14.75)   # runs 0.5 s into the shield
for k in range(int((17.2 - 14.75) / S16)):
    at = 14.75 + k * S16; place(tick(0.09 * (1 - 0.6 * seg_(at, 16.55, 17.2)), 5200 if k % 2 else 4400), at, pan=0.35 if k % 2 else -0.35)
# The dive into the tile (16.55-17.2): a rising sweep that lands on the beat, a bright hit on the white, the groove carries on
place(riser(0.65, 0.45), 16.55); place(whoosh(0.65, True, 0.3), 16.55, 0.2)
place(impact(0.55), 17.2, 0.85); place(blip(2400, 0.2, 0.08), 17.2); place(blip(3600, 0.14, 0.08), 17.24)
# The ribbon: soft eighth-note token ticks under everything from film 1.2 to 24.8, quiet in the silence
for k in range(int((24.8 - 1.2) / (BEAT / 2))):
    at = 1.2 + k * BEAT / 2
    if 13.55 <= at < 14.5: continue
    place(tick(0.03, 6200 if k % 2 else 5600), at, pan=0.5 if k % 2 else -0.5)
# Shield 17.2-20.8: lighter pulse; the swap at 19.2
for k in range(1, int(3.6 / BEAT)): place(kick(0.55, 9), 17.2 + k * BEAT)
place(bass_line(17.2, 20.8, root=82.41, g=0.13), 17.2)
place(fade(drone(3.9, notes=(41.2, 61.74), cut=400, g=0.2), 0.4, 0.3), 16.9)
place(whoosh(0.25, True, 0.35), 18.95); place(blip(1800, 0.22, 0.06), 19.2); place(blip(2400, 0.22, 0.06), 19.3); place(kick(0.6, 8), 19.2)
place(riser(0.7, 0.4), 20.1)
# Verdict 20.8-24.8: the music opens; one pop per row
place(impact(0.9), 20.8, 0.85)
four(20.8, 23.8, 0.75)
for k in range(6): place(hat(0.05, 0.12), 20.8 + k * BEAT + BEAT / 2)
place(bass_line(20.8, 24.0, root=82.41, g=0.24), 20.8)
place(fade(drone(5.25, notes=(41.2, 61.74, 82.41, 123.47), cut=1000, g=0.2), 0.05, 1.2), 20.8)
for at in (21.2, 21.65, 22.1): place(kick(0.35, 14), at); place(tick(0.35, 1400), at)
# Verdict -> logo (23.9-26.05): the rows break into particles that spiral into the rings. One build, no restart at the cut:
# a long riser, kicks that accelerate, glints that climb in pitch as the particles wind in.
place(burst(0.2, 0.22, (3000, 9000)), 23.9)
place(riser(2.15, 0.75), 23.9)
NK = 16
for k in range(NK):
    place(kick(0.3 + 0.03 * k, 10), 23.9 + 2.1 * (k / NK) ** 0.6)
for k in range(24):
    at = 23.95 + 2.05 * (k / 24) ** 0.8; place(blip(1800 + k * 160, 0.05 + 0.003 * k, 0.03), at, pan=0.4 if k % 2 else -0.4)
place(impact(1.2), 26.05)
place(tick(0.3, 3000), 26.25)
chord = drone(4.3, notes=(41.2, 61.74, 82.41, 123.47, 164.81), cut=1400, g=0.28) * np.linspace(1, 0, int(SR * 4.3)) ** 1.5
place(chord, 26.05)

mix = np.stack([L, R], 1)
mix = np.tanh(mix * 1.2) / np.tanh(1.2)
mix *= 10 ** (-1.2 / 20) / np.abs(mix).max()
fade = int(SR * 0.4); mix[-fade:] *= np.linspace(1, 0, fade)[:, None]
with wave.open('assets/audio/score-raw.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((mix * 32767).astype('<i2').tobytes())
print('wrote', DUR, 's')

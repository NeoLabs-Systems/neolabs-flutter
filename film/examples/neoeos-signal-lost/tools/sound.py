"""Score and sound design for the NeoEOS film, written in code (no samples).
Run: python3 tools/sound.py  ->  assets/audio/score.wav (48 kHz stereo).
The splash cues are in global seconds; every film cue after SHIFT is in film
seconds (global minus the 2.8 s splash)."""
import numpy as np, wave
from scipy import signal

SR = 48000
DUR = 27.4
N = int(SR * DUR)
BEAT = 60 / 90  # 90 bpm: the barrage cuts every beat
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
# --- Barrage 0-4.0: kick on every cut, glitch per feed, 16th hats, filtered build
for i in range(6):
    at = i * BEAT
    place(kick(0.9), at)
    place(burst(0.14, 0.28, [(900, 4000), (300, 1800), (60, 900), (500, 3000), (2000, 8000), (1200, 6000)][i]), at + 0.01, pan=(-0.4, 0.4)[i % 2])
for k in range(int(4.0 / (BEAT / 4))):
    place(hat(0.04, 0.10 if k % 2 else 0.16), k * BEAT / 4, pan=0.3 if k % 2 else -0.3)
place(drone(4.0, cut=180, g=0.22), 0)
place(riser(1.3, 0.35), 2.7)
# --- 4.0 slam: feeds hit the globe
place(impact(1.0), 4.0, 0.9)
# --- Globe 4.0-7.4: pad, word ticks, lock, dive riser
place(drone(3.4, cut=420, g=0.3), 4.0)
for k in range(int(3.4 / BEAT)):
    place(kick(0.35, 10), 4.0 + BEAT * (k + 1))
for at in (4.6, 4.76, 4.92, 5.16, 5.32): place(tick(0.22, 2000), at)
place(tick(0.35, 3200), 5.92); place(tick(0.3, 3200), 6.0)
place(riser(0.8, 0.5), 6.6)
place(whoosh(0.5, False, 0.6), 7.38)
# --- Strait 7.4-13.4
place(drone(3.0, notes=(36.71, 43.65, 55.0), cut=260, g=0.34), 7.4)
for k in range(int(3.0 / BEAT)):
    place(kick(0.5, 9), 7.4 + k * BEAT)  # heartbeat pulse
    place(kick(0.28, 12), 7.4 + k * BEAT + 0.18)
place(tick(0.35, 2600), 8.03)  # lock brackets
place(crackle(1.7, 0.32), 8.7)  # GPS jamming builds
place(burst(0.2, 0.35, (300, 5000)), 8.7)
# 10.4 signal lost: everything cuts, one hit, then near silence with a thin ring
place(kick(1.1, 6), 10.4); place(lp(noise(0.25), 3000) * env(0.25, 0.001, 14) * 0.6, 10.4)
place(np.sin(2 * np.pi * 1760 * t_(0.9)) * np.linspace(0.05, 0, int(SR * 0.9)) * 0.5, 10.45)
# 11.3 rewind: falling sweep, then forward scrub
rw = whoosh(0.45, False, 0.7); place(rw[::-1] * 0.8, 11.3)
place(whoosh(1.0, True, 0.35), 11.75)
place(drone(2.1, notes=(36.71, 55.0, 69.3), cut=380, g=0.3), 11.3)
place(kick(0.8, 5), 12.0)  # rendezvous found
place(sub_boom(1.2, 44) * 0.5, 12.0)
place(whoosh(0.4, True, 0.55), 13.0)
# --- SAR 13.4-15.6
place(impact(0.6), 13.4, 0.6)
place(whoosh(0.65, False, 0.4), 13.4)
place(tick(0.4, 1800), 14.1); place(kick(0.6, 8), 14.1)
place(drone(2.2, cut=500, g=0.26), 13.4)
# --- Brief 15.6-20.2: the music opens; rows land
place(impact(0.9), 15.6, 0.85)
for k in range(int(4.6 / BEAT)):
    place(kick(0.75), 15.6 + k * BEAT)
    place(hat(0.05, 0.12), 15.6 + k * BEAT + BEAT / 2)
place(bass_line(15.6, 20.2), 15.6)
place(drone(4.6, notes=(36.71, 55.0, 73.42, 87.31), cut=900, g=0.22), 15.6)
for i in range(5): place(kick(0.3, 14), 15.96 + i * 0.38); place(tick(0.3, 1400), 15.96 + i * 0.38)
place(tick(0.45, 2200), 18.45); place(whoosh(0.3, True, 0.3), 18.3)
# --- Pull-out 20.2-21.6, watches ping, riser into the mark
place(whoosh(0.7, False, 0.55), 20.2)
for i, at in enumerate(np.linspace(20.5, 21.25, 9)): place(tick(0.16, 2600 + 200 * (i % 3)), at, pan=((i % 5) - 2) / 3)
place(riser(1.3, 0.9), 20.3)
for k in range(8): place(kick(0.35 + 0.06 * k, 10), 20.2 + k * BEAT / 4 * (1.6 - k * 0.07))
place(drone(1.4, cut=700, g=0.3), 20.2)
# --- End card 21.6: the mark lands, the chord holds and fades
place(impact(1.2), 21.6)
place(tick(0.3, 3000), 21.98)
chord = drone(3.0, notes=(36.71, 55.0, 73.42, 110.0, 146.83), cut=1400, g=0.28) * np.linspace(1, 0, int(SR * 3.0)) ** 1.5
place(chord, 21.6)

mix = np.stack([L, R], 1)
mix = np.tanh(mix * 1.2) / np.tanh(1.2)
mix *= 10 ** (-1.2 / 20) / np.abs(mix).max()
fade = int(SR * 0.4); mix[-fade:] *= np.linspace(1, 0, fade)[:, None]
with wave.open('assets/audio/score-raw.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((mix * 32767).astype('<i2').tobytes())
print('wrote', DUR, 's')

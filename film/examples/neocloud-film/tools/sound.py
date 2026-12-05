"""Score for the NeoCloud film v2 "Midnight", from the NeoLabs film engine, written in code (no samples).
Run: python3 tools/sound.py  ->  assets/audio/score.wav (48 kHz stereo).
The splash cues are in global seconds; every film cue after SHIFT is in film
seconds (global minus the 2.8 s splash). DUR includes the splash."""
import numpy as np, wave
from scipy import signal

SR = 48000
DUR = 30.6  # the root data-duration
N = int(SR * DUR)
BEAT = 60 / 90  # 90 bpm: the barrage cuts every beat
rs = np.random.default_rng(7)
L = np.zeros(N); R = np.zeros(N)

def t_(d): return np.arange(int(SR * d)) / SR
SHIFT = 0.0  # set to SPL after the splash cues, so film cues use film seconds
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

# --- NeoCloud instruments: the lock click, ciphertext scramble, a glass pad
def clack(g=0.5):
    d = 0.5; t = t_(d)
    click = bp(noise(d), 2500, 9000) * env(d, 0.0003, 120) * 0.9
    ping = (np.sin(2 * np.pi * 2637 * t) + 0.6 * np.sin(2 * np.pi * 4186 * t)) * env(d, 0.0005, 18) * 0.25
    thunk = kick(0.6, 30)[: len(t)]
    x = click + ping; x[: len(thunk)] += thunk
    second = np.zeros_like(x); k = int(SR * 0.045); second[k:] = (bp(noise(d), 3000, 8000) * env(d, 0.0003, 160))[: len(x) - k] * 0.5
    return reverb((x + second) * g, 0.9, 0.25)
def scramble(d, g=0.2, rise=False):
    out = np.zeros(int(SR * d)); r = np.random.default_rng(int(d * 1000) + 3); i = 0
    while i < len(out):
        L_ = int(SR * (0.012 + r.random() * 0.02)); f = 300 + r.random() * 3800
        b = np.sign(np.sin(2 * np.pi * f * np.arange(L_) / SR)) * (0.3 + 0.7 * r.random())
        if r.random() < 0.3: b *= 0
        out[i:i + L_] += b[: len(out) - i]; i += L_
    out = np.round(out * 4) / 4
    e = (t_(d) / d) ** 1.5 if rise else np.ones(len(out))
    return lp(hp(out, 300), 6000) * e * g
def pad(d, notes=(82.41, 123.47, 164.81, 246.94), g=0.18):
    t = t_(d); x = sum(np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 2.003 * t) for f in notes)
    a = np.clip(t / 0.6, 0, 1) * np.clip((d - t) / 0.3, 0, 1)
    return reverb(x * a * g / len(notes), 2.0, 0.35)
EM = (41.2, 61.74, 82.41)  # E minor, darker than NeoEOS's D

def pen(d, g=0.3, seed=1):
    # a pen on glass: band noise, gated by the stroke's rhythm
    r = np.random.default_rng(seed); t = t_(d)
    rate = 9 + 3 * np.sin(2 * np.pi * 0.7 * t)
    gate = 0.35 + 0.65 * np.abs(np.sin(np.pi * np.cumsum(rate) / SR)) ** 1.5
    x = bp(r.standard_normal(len(t)), 1800, 6500) * gate
    e = np.clip(t / 0.03, 0, 1) * np.clip((d - t) / 0.06, 0, 1)
    return x * e * g
def clock(g=0.22, hi=True):
    return tick(g, 2400 if hi else 1700) + np.concatenate([kick(0.12, 40)[: int(SR * 0.03)], np.zeros(0)])[: int(SR * 0.03)] * 0.5

# --- What 0-3.0: files from every device fly into one server
place(drone(3.0, notes=EM, cut=260, g=0.2) * np.linspace(0.3, 1, int(SR * 3.0)), 0)
for k in range(int(3.0 / BEAT)): place(kick(0.45, 10), k * BEAT)
for i, at in enumerate(np.arange(0.35, 2.9, 0.22)): place(glass((659.3, 784.0, 987.8, 1174.7)[i % 4], 0.3, 0.05), at, pan=0.5)
place(tick(0.25, 2200), 0.52)
place(riser(0.6, 0.3), 2.4)
# --- Reach 3.0-7.4: four cuts, a kick and a texture each
CUT = 33 / 30
for i in range(4):
    at = 3.0 + i * CUT; place(kick(0.9), at)
    if i == 0:
        for k in range(4): place(tick(0.2, 3400), at + 0.03 + k * 0.1, pan=(k % 2) * 0.6 - 0.3)
    if i == 1: place(whoosh(0.4, True, 0.18), at + 0.05); place(tick(0.25, 2600), at + 0.4)
    if i == 2: place(burst(0.35, 0.22, (200, 1500)), at + 0.01)
    if i == 3:
        for k in range(8): place(tick(0.14, 3000), at + 0.04 + k * 0.1, pan=(-0.5, 0.5)[k % 2])
for k in range(int(4.4 / (BEAT / 4))):
    place(hat(0.04, 0.09 if k % 2 else 0.14), 3.0 + k * BEAT / 4, pan=0.3 if k % 2 else -0.3)
place(drone(4.4, notes=EM, cut=220, g=0.22), 3.0)
place(riser(1.1, 0.35), 6.3)
# --- Cipher 7.4-9.2: the seal of encryption
place(impact(0.9), 7.4, 0.85)
place(clack(0.6), 7.55)
place(scramble(1.0, 0.08), 7.6, pan=-0.3)
place(pad(1.8), 7.4)
place(whoosh(0.4, True, 0.4), 8.85)
# --- Contract 9.2-13.2: three fields, three links
place(kick(0.7, 7), 9.2); place(pad(4.0, notes=(82.41, 123.47, 164.81, 196.0), g=0.16), 9.2)
place(drone(4.0, notes=EM, cut=340, g=0.2), 9.2)
for k in range(int(4.0 / BEAT)): place(kick(0.35, 10), 9.2 + k * BEAT)
place(tick(0.25, 2000), 9.5)
for i, at in enumerate((9.65, 9.87, 10.09)): place(glass((784.0, 987.8, 1174.7)[i], 0.6, 0.14), at, pan=-0.4 + 0.4 * i)
place(burst(0.15, 0.25, (1500, 7000)), 11.2); place(whoosh(0.35, True, 0.3), 11.0)
for i in range(3):
    place(whoosh(0.45, True, 0.22), 11.45 + i * 0.3, pan=0.2 + 0.25 * i)
    place(glass((987.8, 1174.7, 1318.5)[i], 0.7, 0.13), 11.9 + i * 0.3, pan=0.2 + 0.25 * i)
place(riser(0.6, 0.35), 12.6)
# --- Sign 13.2-20.2: the clock; deadline; one left; silence; the last stroke
SIL, STROKE, DONE = 17.2, 18.45, 19.15
place(kick(1.0, 6), 13.2); place(sub_boom(1.4, 44) * 0.45, 13.2)
place(drone(SIL - 13.2, notes=(41.2, 49.0, 61.74), cut=280, g=0.32), 13.2)
k = 0
while 13.2 + k * BEAT < 15.2 - 0.05:
    place(clock(0.24, k % 2 == 0), 13.2 + k * BEAT); place(kick(0.4, 9), 13.2 + k * BEAT); k += 1
place(pen(0.9, 0.22, 1), 13.55); place(tick(0.3, 1800), 14.55); place(glass(784.0, 0.6, 0.12), 14.56)
place(kick(1.0, 6), 15.2); place(sub_boom(1.2, 41) * 0.5, 15.2); place(burst(0.12, 0.25, (300, 5000)), 15.2)
k = 0
while 15.2 + k * BEAT / 2 < SIL - 0.05:
    place(clock(0.26, k % 2 == 0), 15.2 + k * BEAT / 2)
    if k % 2 == 0: place(kick(0.45, 9), 15.2 + k * BEAT / 2)
    k += 1
place(pen(0.5, 0.18, 2), 15.4); place(tick(0.3, 1800), 15.55)
place(glass(1318.5, 0.9, 0.16), 16.5)                          # the last signer's turn
place(riser(0.7, 0.3), SIL - 0.7)
place(kick(0.9, 7), SIL); place(np.sin(2 * np.pi * 1318.5 * t_(0.8)) * np.linspace(0.04, 0, int(SR * 0.8)) * 0.5, SIL + 0.03)
place(pen(0.65, 0.42, 3), STROKE)                              # the last stroke, alone
place(impact(1.0), DONE, 0.9); place(glass(1318.5, 1.2, 0.16), DONE + 0.02)
# --- Sign end + seal 19.15-24.4: the music opens
for k in range(int((24.4 - DONE) / BEAT)):
    place(kick(0.72), DONE + k * BEAT); place(hat(0.05, 0.11), DONE + k * BEAT + BEAT / 2)
place(bass_line(DONE, 24.4, root=82.41), DONE)
place(drone(24.4 - DONE, notes=(41.2, 61.74, 82.41, 98.0, 123.47), cut=900, g=0.2), DONE)
place(clack(0.8), 20.85); place(sub_boom(1.2, 44) * 0.4, 20.85)   # the digital seal
place(burst(0.12, 0.22, (1500, 7000)), 22.2); place(whoosh(0.3, True, 0.3), 22.0)
place(kick(0.4, 14), 22.6); place(glass(1174.7, 0.8, 0.15), 22.6); place(glass(1568.0, 0.8, 0.12), 22.7)
place(whoosh(0.4, True, 0.45), 24.05)
# --- Mark 24.4-27.8
for k in range(8): place(kick(0.35 + 0.06 * k, 10), 24.4 + k * 0.09)
place(riser(0.7, 0.8), 24.42)
place(impact(1.2), 25.12)
place(clack(0.5), 25.24)
place(glass(1318.5, 1.4, 0.14), 25.7)
chord = drone(2.7, notes=(41.2, 61.74, 82.41, 123.47, 164.81), cut=1400, g=0.28) * np.linspace(1, 0, int(SR * 2.7)) ** 1.5
place(chord, 25.12)

mix = np.stack([L, R], 1)
mix = np.tanh(mix * 1.2) / np.tanh(1.2)
mix *= 10 ** (-1.2 / 20) / np.abs(mix).max()
fade = int(SR * 0.4); mix[-fade:] *= np.linspace(1, 0, fade)[:, None]
with wave.open('assets/audio/score-raw.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((mix * 32767).astype('<i2').tobytes())
# then: ffmpeg -i assets/audio/score-raw.wav -af loudnorm=I=-14:TP=-1.0:LRA=11 assets/audio/score.wav

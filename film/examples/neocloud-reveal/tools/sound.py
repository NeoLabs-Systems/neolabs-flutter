"""Score for the NeoCloud film v2 "Midnight", from the NeoLabs film engine, written in code (no samples).
Run: python3 tools/sound.py  ->  assets/audio/score.wav (48 kHz stereo).
The splash cues are in global seconds; every film cue after SHIFT is in film
seconds (global minus the 2.8 s splash). DUR includes the splash."""
import numpy as np, wave
from scipy import signal

SR = 48000
DUR = 33.0  # the root data-duration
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
SHIFT = 0.0  # every cue below is in global seconds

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


import json
DS, CUT, HIT, LOGO = SPL, 21.8, 22.9, 27.5
B0, BEND = 13.4, 19.0
def pings():        # must match compositions/drift.html
    out, t = [], 1.6
    while t < BEND - 0.05:
        out.append(t)
        t += 1.6 if t < B0 else 1.6 + (0.22 - 1.6) * min(1, max(0, (t - B0) / (BEND - B0))) ** 0.7
    return out
def sonar(g=0.2, f=1318.5):
    d = 1.6; t = t_(d); x = (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 1.5 * t)) * env(d, 0.004, 4.5)
    return reverb(x * g, 2.2, 0.5)
def paper(g=0.15, f=2200):
    x = bp(noise(0.06), f * 0.6, f * 2.2) * env(0.06, 0.0005, 70)
    x = x * g; x[: int(SR * 0.03)] += tick(g * 0.5, f); return reverb(x, 1.0, 0.4)
def swell(d, notes, cut, g):
    x = drone(d, notes=notes, cut=cut, g=g); return x * np.sin(np.pi * np.linspace(0, 1, len(x))) ** 1.5
EMs = (41.2, 61.74)
# --- Drift: room tone, the gold file's ping, a paper tick per file
room = lp(noise(BEND), 300) * 0.05 + drone(BEND, notes=(41.2,), cut=90, g=0.2)
place(room * np.linspace(0.35, 1.0, len(room)) ** 1.5, DS)
for p in pings():
    k = min(1, max(0, (p - B0) / (BEND - B0)))
    place(sonar(0.2 + 0.1 * k, 1318.5 if k < 0.5 else 1568.0), DS + p, pan=0.25)
    place(lp(kick(0.35 + 0.4 * k, 10), 150), DS + p)
files = json.load(open('tools/files.json'))
FQ = {'photo': 2400, 'contract': 1600, 'scan': 2000, 'video': 2800}
for f in files:
    if f['k'] != 'late': place(paper(0.17, FQ[f['k']]), DS + f['A'], pan=float(np.clip((f['x'] - 960) / 900, -0.8, 0.8)))
place(swell(3.6, EMs, 260, 0.22), DS + 2.2)
for i in range(4): place(lp(kick(0.45, 7), 300), DS + 6.2 + i * 0.6); place(sub_boom(0.8, 46) * 0.18, DS + 6.2 + i * 0.6)
place(swell(4.0, (41.2, 61.74, 98.0), 300, 0.22), DS + 10.2)
# Build: the core ignites, gravity drone, every capture a tick, swirling whooshes, a riser.
place(sub_boom(2.5, 40) * 0.6, DS + 13.5); place(glass(659.3, 2.0, 0.18), DS + 13.5)
bd = BEND - B0
bdr = lp(drone(bd, notes=(41.2, 61.74, 82.41), cut=300, g=0.3), 1400, 2) * (0.4 + np.linspace(0, 1, int(SR * bd)) ** 2)
place(bdr, DS + B0)
rc = np.random.default_rng(3)
for f in files:
    place(tick(0.05 + 0.05 * (f['C'] - B0) / bd, rc.uniform(1400, 4200)), DS + f['C'], pan=rc.uniform(-0.9, 0.9))
    place(tick(0.04, 900), DS + f['C'] + 1.6, pan=rc.uniform(-0.5, 0.5))  # lands in its slot
for i, at in enumerate(np.arange(B0 + 0.6, BEND - 0.4, 0.9)):
    place(whoosh(0.8, True, 0.12 + 0.05 * i), DS + at, pan=(-0.6, 0.6)[i % 2])
place(riser(bd, 0.75), DS + B0)
sh = np.sin(2 * np.pi * np.cumsum(61.74 * 2 ** (t_(bd) / bd * 2.5)) / SR) * (t_(bd) / bd) ** 3 * 0.25
place(lp(sh, 2000), DS + B0)
place(crackle(0.6, 0.3), DS + BEND - 0.6)
a, b, c = int(DS * SR), int((DS + B0) * SR), int(CUT * SR)
gc_ = np.concatenate([np.full(b - a, 0.5), 0.5 + 0.35 * np.linspace(0, 1, c - b) ** 1.5])
L[a:c] *= gc_; R[a:c] *= gc_
k = int(CUT * SR); f_ = int(SR * 0.003)
L[k - f_:k] *= np.linspace(1, 0, f_); R[k - f_:k] *= np.linspace(1, 0, f_); L[k:] = 0; R[k:] = 0
# --- Orbit: braam + impact + the lock, pad, the last files home, the shrink
def braam(d=3.2, g=0.5, notes=(41.2, 82.41, 123.47, 164.81)):
    x = sum(saw(fq, d) + saw(fq * 1.006, d) + saw(fq * 0.995, d) for fq in notes)
    out = np.zeros_like(x); sg = 1024; zi = None
    for i in range(0, len(x), sg):
        tt = i / SR; fc = 180 + 2600 * np.exp(-tt * 2.2) * min(1, tt / 0.04 + 0.05)
        sos = signal.butter(2, min(fc, 9000), 'low', fs=SR, output='sos')
        if zi is None: zi = signal.sosfilt_zi(sos) * 0
        out[i:i + sg], zi = signal.sosfilt(sos, x[i:i + sg], zi=zi)
    return reverb(np.tanh(out * 1.8) * env(d, 0.01, 0.9) * g, 2.8, 0.3)
place(braam(3.6, 0.55), HIT); place(impact(1.3), HIT); place(clack(0.5), HIT + 0.02)
place(hp(noise(2.0), 3000) * env(2.0, 0.001, 2.2) * 0.12, HIT)
place(pad(4.4, (82.41, 123.47, 164.81, 246.94), 0.5), HIT + 0.3)
for j in range(len([i for i in range(len(files)) if i % 25 == 3])):
    place(paper(0.2, 2600 - 120 * j), HIT + 0.8 + j * 0.18, pan=(j % 3 - 1) * 0.5)
place(whoosh(1.0, False, 0.45), HIT + 2.6)
place(riser(1.9, 0.7), LOGO - 1.9)
# --- Mark
place(impact(0.9), LOGO)
place(glass(1318.5, 1.4, 0.16), LOGO + 0.38)
chord = drone(5.5, notes=(41.2, 61.74, 82.41, 123.47, 164.81), cut=1400, g=0.28) * np.linspace(1, 0, int(SR * 5.5)) ** 1.6
place(chord, LOGO)

mix = np.stack([L, R], 1)
mix = np.tanh(mix * 1.2) / np.tanh(1.2)
mix *= 10 ** (-1.2 / 20) / np.abs(mix).max()
fade = int(SR * 0.4); mix[-fade:] *= np.linspace(1, 0, fade)[:, None]
with wave.open('assets/audio/score-raw.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((mix * 32767).astype('<i2').tobytes())
# then: ffmpeg -i assets/audio/score-raw.wav -af loudnorm=I=-14:TP=-1.0:LRA=11 assets/audio/score.wav

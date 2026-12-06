"""Score and sound design for the NeoEOS reveal, written in code (no samples).
Run: python3 tools/sound.py  ->  assets/audio/score.wav (48 kHz stereo).
The splash cues are in global seconds; every film cue after SHIFT is in film
seconds (global minus the 2.8 s splash)."""
import numpy as np, wave
from scipy import signal

SR = 48000
DUR = 33.0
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
SHIFT = 0.0  # every cue below is in global seconds

import json
LS = SPL            # listen scene starts here
CUT = 21.8          # riser cuts dead; digital silence until the hit
HIT = 22.9
LOGO = 27.5
B0, BEND = 13.4, 19.0
def beats():        # must match compositions/listen.html
    out, t = [], 1.6
    while t < BEND - 0.05:
        out.append(t)
        t += 1.5 if t < B0 else 1.5 + (0.25 - 1.5) * min(1, max(0, (t - B0) / (BEND - B0))) ** 0.7
    return out
def swell(d, notes, cut, g):
    x = drone(d, notes=notes, cut=cut, g=g); e = np.sin(np.pi * np.linspace(0, 1, len(x))) ** 1.5
    return x * e

# --- Listen: room tone, the heartbeat, a tick per blip
room = lp(noise(BEND), 260) * 0.05 + drone(BEND, notes=(36.71,), cut=90, g=0.2)
room *= np.linspace(0.35, 1.0, len(room)) ** 1.5
place(room, LS)
for i, bt in enumerate(beats()):
    k = min(1, max(0, (bt - B0) / (BEND - B0)))
    gain = 0.42 + 0.45 * k
    place(lp(kick(gain, 9), 160), LS + bt); place(lp(kick(gain * 0.55, 12), 140), LS + bt + max(0.08, 0.22 - 0.14 * k))
FREQ = {'ship': 1800, 'air': 2700, 'rail': 1350}
for b in json.load(open('tools/blips.json')):
    lon0 = -15 + 40 * b['t'] / BEND
    pan = float(np.clip((b['lo'] - lon0) / 80, -0.8, 0.8))
    if b['k'] == 'quake':
        place(lp(sub_boom(0.9, 38), 200) * 0.35, LS + b['t']); place(lp(noise(0.6), 400) * env(0.6, 0.02, 5) * 0.12, LS + b['t'], pan=pan)
    else:
        place(reverb(tick(0.16, FREQ[b['k']]), 1.2, 0.45), LS + b['t'], pan=pan)
# Lines: a low swell under each; a soft low hit per word in the list.
place(swell(3.6, (36.71, 55.0), 260, 0.22), LS + 2.2)
for i in range(4): place(lp(kick(0.45, 7), 300), LS + 6.2 + i * 0.6); place(sub_boom(0.8, 42) * 0.18, LS + 6.2 + i * 0.6)
place(swell(4.0, (36.71, 55.0, 87.31), 300, 0.22), LS + 10.2)
# Build: drone opens, ticks thicken into a wash, a long riser, the shudder.
bd = BEND - B0
bdr = drone(bd, notes=(36.71, 55.0, 73.42), cut=300, g=0.3)
op = np.linspace(0, 1, len(bdr)) ** 2
bdr = lp(bdr, 1400, 2) * (0.4 + op)
place(bdr, LS + B0)
rng2 = np.random.default_rng(5); t = 0.0
while t < bd:
    rate = 4 * np.exp(0.77 * t)
    place(tick(0.05 + 0.04 * t / bd, rng2.uniform(1200, 4200)), LS + B0 + t, pan=rng2.uniform(-0.9, 0.9))
    t += rng2.exponential(1 / rate)
rs_ = riser(bd, 0.75); place(rs_, LS + B0)
sh = np.sin(2 * np.pi * np.cumsum(55 * 2 ** (t_(bd) / bd * 2.5)) / SR) * (t_(bd) / bd) ** 3 * 0.25
place(lp(sh, 2000), LS + B0)
place(crackle(0.6, 0.35), LS + BEND - 0.6)
# Keep the listen section well under the hit: 0.5 until the build, rising to 0.85 at the cut.
a, b, c = int(LS * SR), int((LS + B0) * SR), int(CUT * SR)
gcurve = np.concatenate([np.full(b - a, 0.5), 0.5 + 0.35 * np.linspace(0, 1, c - b) ** 1.5])
L[a:c] *= gcurve; R[a:c] *= gcurve
# Dead cut: nothing from CUT until the hit.
k = int(CUT * SR); f = int(SR * 0.003)
L[k - f:k] *= np.linspace(1, 0, f); R[k - f:k] *= np.linspace(1, 0, f); L[k:] = 0; R[k:] = 0

# --- Reveal: braam + impact, pad under the turn, watch pings, the shrink
def braam(d=3.2, g=0.5):
    t = t_(d); x = sum(saw(fq, d) + saw(fq * 1.006, d) + saw(fq * 0.995, d) for fq in (36.71, 73.42, 110.0, 146.83))
    out = np.zeros_like(x); seg_ = 1024; zi = None
    for i in range(0, len(x), seg_):
        tt = i / SR; fc = 180 + 2600 * np.exp(-tt * 2.2) * min(1, tt / 0.04 + 0.05)
        sos = signal.butter(2, min(fc, 9000), 'low', fs=SR, output='sos')
        if zi is None: zi = signal.sosfilt_zi(sos) * 0
        out[i:i + seg_], zi = signal.sosfilt(sos, x[i:i + seg_], zi=zi)
    out = np.tanh(out * 1.8) * env(d, 0.01, 0.9)
    return reverb(out * g, 2.8, 0.3)
place(braam(3.6, 0.55), HIT); place(impact(1.3), HIT)
place(hp(noise(2.0), 3000) * env(2.0, 0.001, 2.2) * 0.12, HIT)
place(drone(4.6, notes=(36.71, 55.0, 73.42, 110.0), cut=900, g=0.22) * np.linspace(0.3, 1, int(SR * 4.6)), HIT + 0.4)
rp = np.random.default_rng(55)
for i in range(11): place(tick(0.14, 2600 + 300 * (i % 4)), HIT + 0.85 + rp.uniform(0, 1.5), pan=rp.uniform(-0.7, 0.7))
place(whoosh(1.0, False, 0.45), HIT + 2.6)
place(riser(1.9, 0.7), LOGO - 1.9)
# --- Logo: a smaller hit, the dot's tick, the chord rings out
place(impact(0.9), LOGO)
place(glass(1174.7, 1.4, 0.16), LOGO + 0.38)
chord = drone(5.5, notes=(36.71, 55.0, 73.42, 110.0, 146.83), cut=1400, g=0.28) * np.linspace(1, 0, int(SR * 5.5)) ** 1.6
place(chord, LOGO)

mix = np.stack([L, R], 1)
mix = np.tanh(mix * 1.2) / np.tanh(1.2)
mix *= 10 ** (-1.2 / 20) / np.abs(mix).max()
fade = int(SR * 0.4); mix[-fade:] *= np.linspace(1, 0, fade)[:, None]
with wave.open('assets/audio/score-raw.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((mix * 32767).astype('<i2').tobytes())
print('wrote', DUR, 's')

"""Seeded file tiles for the drift scene, shared by picture and sound.
Writes assets/files.js (window.FILES) and tools/files.json.
Times are drift-scene seconds (global minus 2.8). Each tile has a slot in the logo
(ring 0 = inner r17, ring 1 = outer r30, ring 2 = the core) that it falls into."""
import json, math, random
random.seed(21)
S = 11.0; TILE = 22; STEP = 27
ARCS = {0: (17, 7, 78 / 17), 1: (30, 112, 150 / 30)}  # radius, start deg, span rad (screen angles, as the SVG)
slots = []
for ring, (r, a0, span) in ARCS.items():
    for row in (-1.25, 1.25):
        rr = r + row; n = int(span * rr * S / STEP)
        for k in range(n):
            slots.append({'ring': ring, 'a': round((k + 0.5) / n * span, 4), 'r': rr})
for yy in range(-3, 4):  # core disc
    for xx in range(-3, 4):
        x, y = xx * STEP + (yy % 2) * STEP / 2, yy * STEP * 0.87
        if math.hypot(x, y) <= 7 * S - 8:
            slots.append({'ring': 2, 'a': round(math.atan2(y, x), 4), 'r': round(math.hypot(x, y) / S, 3)})
random.shuffle(slots)
B0, END = 13.4, 19.0
KIND = {'photo': [0, 5, 8, 12, 16, 18, 21], 'contract': [1, 2, 9, 17], 'scan': [6, 13, 20, 23], 'video': [4, 14]}
tiles = []
def early(t, kind, x=None, y=None):
    i = random.choice(KIND[kind])
    if x is None:
        while True:
            x, y = random.uniform(140, 1780), random.uniform(120, 960)
            if not (560 < x < 1360 and 470 < y < 680): break  # keep the line clear
    ang = math.atan2(y - 540, x - 960); sp = random.uniform(6, 14)
    tiles.append({'A': round(t, 3), 'x': round(x), 'y': round(y), 'vx': round(math.cos(ang) * sp, 2), 'vy': round(math.sin(ang) * sp, 2),
                  'i': i, 'k': kind, 'sz': random.choice([40, 48, 56])})
t = 2.9
while t < 13.2:
    if not (6.0 < t < 8.5):
        early(t, random.choice(['photo'] * 3 + ['contract', 'scan', 'video']))
    rate = 0.9 + 2.2 * ((t - 2.9) / 10.3) ** 1.5
    t += random.expovariate(rate) * 0.6 + 0.4 / rate * 0.4
for w, kind in enumerate(['photo', 'contract', 'scan', 'video']):
    cx, cy = [(520, 330), (1400, 300), (560, 800), (1380, 820)][w]
    for j in range(5):
        early(6.2 + w * 0.6 + j * 0.06, kind, cx + random.uniform(-150, 150), cy + random.uniform(-90, 90))
n_early = len(tiles)
# Capture: early tiles fall first (13.6-15.2); the rest fly in from off screen on an accelerating curve.
for tl_ in tiles: tl_['C'] = round(13.6 + random.uniform(0, 1.6), 3)
K = 0.9; EK = math.exp(K * 3.6) - 1
for j in range(len(slots) - n_early):
    u = random.random(); A = B0 + 0.4 + math.log(1 + u * EK) / K  # 13.8 .. 17.4
    ang = random.uniform(0, 6.283); d = random.uniform(1150, 1400)
    tiles.append({'A': round(A, 3), 'C': round(A, 3), 'x': round(960 + math.cos(ang) * d), 'y': round(540 + math.sin(ang) * d * 0.7), 'vx': 0, 'vy': 0,
                  'i': random.randrange(24), 'k': 'late', 'sz': 40})
for tl_, sl in zip(tiles, slots): tl_.update(sl)
json.dump(tiles, open('tools/files.json', 'w'))
open('assets/files.js', 'w').write('window.FILES=' + json.dumps(tiles, separators=(',', ':')) + ';\n')
print(len(slots), 'slots', n_early, 'early')

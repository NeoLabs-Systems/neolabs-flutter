"""Seeded signal blips for the listen scene, shared by picture and sound.
Writes assets/blips.js (window.BLIPS) and tools/blips.json.
Times are listen-scene seconds (global minus 2.8)."""
import json, math, re, random
random.seed(11)
D = math.pi / 180
src = open('assets/landdots.js').read()
LAND = [tuple(map(float, m)) for m in re.findall(r'\[(-?[\d.]+),(-?[\d.]+)\]', src)]
cells = {(round(lo / 1.5), round(la / 1.5)) for lo, la in LAND}
is_land = lambda lo, la: (round(lo / 1.5), round(la / 1.5)) in cells

def view(t):  # must match listen.html
    return -15 + 40 * t / 19.0, 18.0
def z_of(lo, la, t):
    lon0, lat0 = view(t); l = (lo - lon0) * D; p = la * D; p0 = lat0 * D
    return math.sin(p0) * math.sin(p) + math.cos(p0) * math.cos(p) * math.cos(l)

RAIL = [p for p in LAND if (-10 < p[0] < 30 and 44 < p[1] < 66) or (130 < p[0] < 142 and 32 < p[1] < 40) or (-80 < p[0] < -70 and 38 < p[1] < 45)]
QUAKE = [(142, 38), (140, 36), (125, 7), (120, 23), (95, 3), (128, -3), (-72, -33), (-77, -12), (-155, 19), (28, 39), (44, 38),
         (70, 36), (85, 28), (174, -41), (-122, 37), (-99, 17), (22, 38), (13, 42), (-90, 14), (167, -15)]
def place(kind, t):
    for _ in range(400):
        if kind == 'ship':
            lo, la = random.uniform(-70, 120), random.uniform(-40, 60)
            if is_land(lo, la) or is_land(lo + 1.5, la) or is_land(lo - 1.5, la): continue
        elif kind == 'air':
            lo, la = random.uniform(-70, 120), random.uniform(-35, 62)
        elif kind == 'rail':
            lo, la = random.choice(RAIL); lo += random.uniform(-.4, .4); la += random.uniform(-.4, .4)
        else:
            lo, la = random.choice(QUAKE); lo += random.uniform(-2, 2); la += random.uniform(-2, 2)
        if z_of(lo, la, t) > 0.3: return round(lo, 2), round(la, 2)
    return None

blips = []
def add(t, kind):
    p = place(kind, t)
    if p: blips.append({'t': round(t, 3), 'k': kind, 'lo': p[0], 'la': p[1], 'h': round(random.uniform(0, 6.283), 2)})

KINDS = ['ship'] * 4 + ['air'] * 3 + ['rail'] * 2 + ['quake']
# Sparse phase: first blip during the first line, density rising to ~2.5/s.
t = 2.9
while t < 13.4:
    if not (6.0 < t < 8.5):  # the word list brings its own bursts
        add(t, random.choice(KINDS))
    rate = 0.5 + 2.0 * ((t - 2.9) / 10.5) ** 1.6
    t += random.expovariate(rate) * 0.6 + 0.4 / rate * 0.4
# Word bursts: Ships. Flights. Trains. Tremors.
for i, kind in enumerate(['ship', 'air', 'rail', 'quake']):
    t0 = 6.2 + i * 0.6
    n = 7 if kind != 'quake' else 3
    for j in range(n):
        add(t0 + 0.02 + j * (0.32 / n) + random.uniform(0, 0.03), kind)
blips.sort(key=lambda b: b['t'])
json.dump(blips, open('tools/blips.json', 'w'))
open('assets/blips.js', 'w').write('window.BLIPS=' + json.dumps(blips, separators=(',', ':')) + ';\n')
print(len(blips), 'blips')

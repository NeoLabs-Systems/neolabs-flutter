// Shared drawing helpers for the NeoEOS film. Everything is a function of time.
(function () {
  const D2R = Math.PI / 180;
  const C = {
    ground: '#0e1511', panel: '#141c17', ink: '#e0f0e0', muted: '#828c7c', soft: '#aeb7a6',
    green: '#7dbf86', gold: '#e1b052', land: '#1a251e', line: 'rgba(224,240,224,0.10)',
  };

  function rng(seed) {
    let a = seed >>> 0;
    return function () {
      a = (a + 0x6d2b79f5) >>> 0;
      let t = a;
      t = Math.imul(t ^ (t >>> 15), t | 1);
      t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const lerp = (a, b, t) => a + (b - a) * t;
  const seg = (t, a, b) => clamp((t - a) / (b - a), 0, 1);
  const easeOut = t => 1 - Math.pow(1 - t, 3);
  const expoOut = t => (t >= 1 ? 1 : 1 - Math.pow(2, -10 * t));
  const inOut = t => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2);
  const expoIn = t => (t <= 0 ? 0 : Math.pow(2, 10 * t - 10));

  // Orthographic projection. Returns [x, y, z]; z < 0 is the far side.
  function ortho(lon, lat, v) {
    const l = (lon - v.lon0) * D2R, p = lat * D2R, p0 = v.lat0 * D2R;
    const cp = Math.cos(p);
    const x = cp * Math.sin(l);
    const y = Math.cos(p0) * Math.sin(p) - Math.sin(p0) * cp * Math.cos(l);
    const z = Math.sin(p0) * Math.sin(p) + Math.cos(p0) * cp * Math.cos(l);
    return [v.cx + v.R * x, v.cy - v.R * y, z];
  }

  // Great-circle interpolation.
  function gc(a, b, f) {
    const [l1, p1] = [a[0] * D2R, a[1] * D2R], [l2, p2] = [b[0] * D2R, b[1] * D2R];
    const d = 2 * Math.asin(Math.sqrt(Math.sin((p2 - p1) / 2) ** 2 + Math.cos(p1) * Math.cos(p2) * Math.sin((l2 - l1) / 2) ** 2));
    if (d === 0) return a;
    const A = Math.sin((1 - f) * d) / Math.sin(d), B = Math.sin(f * d) / Math.sin(d);
    const x = A * Math.cos(p1) * Math.cos(l1) + B * Math.cos(p2) * Math.cos(l2);
    const y = A * Math.cos(p1) * Math.sin(l1) + B * Math.cos(p2) * Math.sin(l2);
    const z = A * Math.sin(p1) + B * Math.sin(p2);
    return [Math.atan2(y, x) / D2R, Math.atan2(z, Math.sqrt(x * x + y * y)) / D2R];
  }

  // Land lookup from the baked dot grid (1.1 deg cells).
  const landCells = new Set();
  (window.LAND_DOTS || []).forEach(([lo, la]) => landCells.add(Math.round(lo / 1.5) + ':' + Math.round(la / 1.5)));
  const isLand = (lo, la) => landCells.has(Math.round(lo / 1.5) + ':' + Math.round(la / 1.5));

  // Synthetic world traffic: illustrative, seeded.
  const HUBS = [[-73.8, 40.6], [-0.45, 51.5], [2.5, 49.0], [8.6, 50.0], [55.4, 25.25], [51.6, 25.3], [103.99, 1.36], [139.8, 35.55],
    [-118.4, 33.9], [-87.9, 41.98], [116.6, 40.1], [121.8, 31.15], [113.9, 22.3], [77.1, 28.6], [72.87, 19.1], [28.8, 41.26],
    [37.4, 55.97], [151.2, -33.9], [-46.5, -23.4], [18.6, -33.97], [31.4, 30.1], [-3.6, 40.5], [12.25, 41.8], [24.96, 60.3],
    [11.1, 60.2], [-79.6, 43.7], [-99.07, 19.4], [126.45, 37.46], [100.75, 13.69], [-58.5, -34.8], [36.9, -1.3], [3.3, 6.6]];
  function makeTraffic() {
    const r = rng(7);
    const flights = [];
    for (let i = 0; i < 420; i++) {
      const a = HUBS[Math.floor(r() * HUBS.length)];
      let b = HUBS[Math.floor(r() * HUBS.length)];
      if (a === b) b = HUBS[(HUBS.indexOf(a) + 5) % HUBS.length];
      flights.push({ a, b, f: r(), s: 0.02 + r() * 0.03 });
    }
    const ships = [];
    let guard = 0;
    while (ships.length < 1400 && guard++ < 20000) {
      // Bias toward real shipping belts.
      const belts = [[[-75, 35], [-10, 45]], [[-10, 36], [32, 32]], [[32, 30], [44, 12]], [[44, 12], [78, 6]], [[50, 26], [60, 22]],
        [[78, 6], [104, 2]], [[104, 2], [122, 30]], [[122, 30], [140, 35]], [[-80, 8], [-120, 30]], [[-40, -25], [20, -36]], [[5, 54], [25, 58]]];
      const [p, q] = belts[Math.floor(r() * belts.length)];
      const f = r();
      const lo = lerp(p[0], q[0], f) + (r() - 0.5) * 9, la = lerp(p[1], q[1], f) + (r() - 0.5) * 6;
      if (isLand(lo, la)) continue;
      ships.push({ lo, la, h: Math.atan2(q[1] - p[1], q[0] - p[0]) + (r() < 0.5 ? Math.PI : 0) + (r() - 0.5) * 0.4 });
    }
    const trains = [];
    const railRegions = [[[22, 60], [28, 66]], [[6, 59], [12, 64]], [[-72, 42], [-70.8, 42.6]], [[4, 47], [16, 53]], [[135, 34], [140, 36]]];
    for (let i = 0; i < 260; i++) {
      const [p, q] = railRegions[Math.floor(r() * railRegions.length)];
      trains.push({ lo: lerp(p[0], q[0], r()), la: lerp(p[1], q[1], r()), d: r() * Math.PI * 2 });
    }
    return { flights, ships, trains };
  }
  const TRAFFIC = makeTraffic();

  function sizeCanvas(cv) {
    cv.width = 1920; cv.height = 1080;
    const ctx = cv.getContext('2d');
    return ctx;
  }

  // Dot-matrix globe with traffic. o: {lon0, lat0, R, cx, cy, t, land, air, sea, rail, converge}
  function drawGlobe(ctx, o) {
    const v = o;
    const g = ctx;
    // Disc.
    g.fillStyle = '#111b15';
    g.beginPath(); g.arc(v.cx, v.cy, v.R, 0, Math.PI * 2); g.fill();
    g.strokeStyle = 'rgba(224,240,224,0.16)'; g.lineWidth = 1.5; g.stroke();
    // Graticule.
    g.strokeStyle = 'rgba(224,240,224,0.05)'; g.lineWidth = 1;
    for (let lo = -180; lo < 180; lo += 30) {
      g.beginPath(); let pen = false;
      for (let la = -85; la <= 85; la += 5) { const [x, y, z] = ortho(lo, la, v); if (z > 0) { pen ? g.lineTo(x, y) : g.moveTo(x, y); pen = true; } else pen = false; }
      g.stroke();
    }
    for (let la = -60; la <= 60; la += 30) {
      g.beginPath(); let pen = false;
      for (let lo = -180; lo <= 180; lo += 5) { const [x, y, z] = ortho(lo, la, v); if (z > 0) { pen ? g.lineTo(x, y) : g.moveTo(x, y); pen = true; } else pen = false; }
      g.stroke();
    }
    // Land dots.
    const ds = Math.max(1.2, v.R / 260);
    const land = o.land == null ? 1 : o.land;
    for (const [lo, la] of window.LAND_DOTS) {
      const [x, y, z] = ortho(lo, la, v);
      if (z <= 0.02 || x < -10 || x > 1930 || y < -10 || y > 1090) continue;
      g.fillStyle = `rgba(174,183,166,${(0.18 + 0.5 * z) * land})`;
      g.fillRect(x - ds / 2, y - ds / 2, ds, ds);
    }
    const conv = o.converge == null ? 1 : o.converge;
    const fly = (x, y, i) => {
      if (conv >= 1) return [x, y];
      const r = rng(i * 13 + 5); const ang = r() * Math.PI * 2, dist = 900 + r() * 700;
      const e = expoOut(clamp(conv * 1.4 - r() * 0.4, 0, 1));
      return [lerp(v.cx + Math.cos(ang) * dist, x, e), lerp(v.cy + Math.sin(ang) * dist, y, e)];
    };
    const t = o.t || 0;
    // Sea traffic.
    if (o.sea !== 0) {
      g.fillStyle = C.green;
      TRAFFIC.ships.forEach((s, i) => {
        const lo = s.lo + Math.cos(s.h) * t * 0.25, la = s.la + Math.sin(s.h) * t * 0.25;
        if (isLand(lo, la)) return;
        const [x0, y0, z] = ortho(lo, la, v); if (z <= 0.05) return;
        const [x, y] = fly(x0, y0, i);
        g.globalAlpha = (0.35 + 0.65 * z) * (o.sea == null ? 1 : o.sea);
        g.fillRect(x - 1.3, y - 1.3, 2.6, 2.6);
      });
    }
    // Air traffic: arcs with heads.
    if (o.air !== 0) {
      g.lineWidth = 1;
      TRAFFIC.flights.forEach((f, i) => {
        const p = (f.f + t * f.s) % 1;
        const head = gc(f.a, f.b, p), tail = gc(f.a, f.b, Math.max(0, p - 0.08));
        const [hx0, hy0, hz] = ortho(head[0], head[1], v), [tx0, ty0, tz] = ortho(tail[0], tail[1], v);
        if (hz <= 0.05 || tz <= 0.05) return;
        const [hx, hy] = fly(hx0, hy0, i + 5000), [tx, ty] = fly(tx0, ty0, i + 5000);
        const a = (0.3 + 0.7 * hz) * (o.air == null ? 1 : o.air);
        g.strokeStyle = `rgba(236,239,229,${a * 0.35})`;
        g.beginPath(); g.moveTo(tx, ty); g.lineTo(hx, hy); g.stroke();
        g.globalAlpha = a; g.fillStyle = '#ecefe5'; g.fillRect(hx - 1.5, hy - 1.5, 3, 3);
      });
    }
    // Rail.
    if (o.rail !== 0) {
      g.fillStyle = C.gold;
      TRAFFIC.trains.forEach((s, i) => {
        const lo = s.lo + Math.cos(s.d) * t * 0.3, la = s.la + Math.sin(s.d) * t * 0.15;
        const [x0, y0, z] = ortho(lo, la, v); if (z <= 0.05) return;
        const [x, y] = fly(x0, y0, i + 9000);
        g.globalAlpha = (0.4 + 0.6 * z) * (o.rail == null ? 1 : o.rail);
        g.fillRect(x - 1.6, y - 1.6, 3.2, 3.2);
      });
    }
    g.globalAlpha = 1;
  }

  // Ship glyph.
  function ship(g, x, y, h, size, color) {
    g.save(); g.translate(x, y); g.rotate(h);
    g.fillStyle = color;
    g.beginPath(); g.moveTo(size, 0); g.lineTo(-size * 0.7, size * 0.55); g.lineTo(-size * 0.35, 0); g.lineTo(-size * 0.7, -size * 0.55); g.closePath(); g.fill();
    g.restore();
  }


  // The NeoEOS mark's halftone dots (design/logo/build.py): [x, y, r] in the 100-unit box.
  function markDots() {
    const L = [0.62, -0.64, 0.46], n = Math.hypot(...L), t = 18 * D2R, out = [];
    for (let lat = -88 + 5; lat <= 88; lat += 11) {
      const p = lat * D2R, m = Math.max(1, Math.round(34 * Math.cos(p)));
      for (let k = 0; k < m; k++) {
        const l = (k * 360 / m + lat * 1.7) * D2R;
        const x = Math.cos(p) * Math.sin(l);
        const y = Math.cos(t) * Math.sin(p) - Math.sin(t) * Math.cos(p) * Math.cos(l);
        const z = Math.sin(t) * Math.sin(p) + Math.cos(t) * Math.cos(p) * Math.cos(l);
        if (z <= 0.06) continue;
        const lit = Math.max(0, (x * L[0] - y * L[1] + z * L[2]) / n);
        out.push([48 + 25 * x, 52 - 25 * y, 0.3 + 1.45 * Math.pow(lit, 1.4)]);
      }
    }
    return out;
  }
  const MARK = markDots();
  // Draw the mark's dots for a globe of radius R centred at (cx, cy).
  function drawMark(g, cx, cy, R, alpha) {
    const k = R / 25; g.globalAlpha = alpha; g.fillStyle = '#ecefe5';
    for (const [x, y, r] of MARK) { g.beginPath(); g.arc(cx + (x - 48) * k, cy + (y - 52) * k, r * k, 0, 6.283); g.fill(); }
    g.globalAlpha = 1;
  }

  function fmt(n) { return Math.round(n).toLocaleString('en-US'); }

  window.EOS = { drawMark, C, rng, clamp, lerp, seg, easeOut, expoOut, expoIn, inOut, ortho, gc, isLand, TRAFFIC, drawGlobe, ship, sizeCanvas, fmt };
})();

// Shared helpers for the NeoRouter film. Everything is a function of time.
(function () {
  const C = { ground: '#0e1511', panel: '#141c17', ink: '#e0f0e0', ink2: '#ecefe5', muted: '#828c7c', soft: '#aeb7a6',
    green: '#7dbf86', gold: '#e1b052', line: 'rgba(224,240,224,0.10)', olive: '#5a5a40' };
  function rng(seed) {
    let a = seed >>> 0;
    return function () {
      a = (a + 0x6d2b79f5) >>> 0; let t = a;
      t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const lerp = (a, b, t) => a + (b - a) * t;
  const seg = (t, a, b) => clamp((t - a) / (b - a), 0, 1);
  const easeOut = t => 1 - Math.pow(1 - t, 3);
  const expoOut = t => (t >= 1 ? 1 : 1 - Math.pow(2, -10 * t));
  const expoIn = t => (t <= 0 ? 0 : Math.pow(2, 10 * t - 10));
  const inOut = t => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2);
  const fmt = n => Math.round(n).toLocaleString('en-US');
  // Providers on the routing ring (real NeoRouter providers; the traffic is illustrative).
  const PROVIDERS = ['Groq', 'Gemini', 'Cerebras', 'Mistral', 'OpenRouter', 'NVIDIA NIM', 'DeepSeek', 'Local GPU'];
  // Packets travelling a straight segment: calls f(x, y, k) for each packet.
  function packets(x0, y0, x1, y1, t, speed, gap, f) {
    const len = Math.hypot(x1 - x0, y1 - y0); const n = Math.ceil(len / gap) + 1;
    for (let i = 0; i < n; i++) {
      const d = ((i * gap + t * speed) % (n * gap)); if (d > len) continue;
      const k = d / len; f(lerp(x0, x1, k), lerp(y0, y1, k), k);
    }
  }

  // The verdict → logo gesture, shared by both scenes so the cut is invisible.
  // T = 0 at verdict 3.1 s; T = 0.9 at the cut; T = 2.2 at mark 1.3 s, when the rings land.
  // The verdict rows' text breaks into particles (sampled from the text itself), which spiral into the logo's two rings.
  const FLOCK = { pts: null };
  const LOGO = { x: 527 + 85, y: 350 + 85, K: 1.7 };
  function flockPoints() {
    if (FLOCK.pts) return FLOCK.pts;
    const W = 1920, H = 1080, oc = document.createElement('canvas'); oc.width = W; oc.height = H;
    const c = oc.getContext('2d'); c.textBaseline = 'middle';
    const sx = x => 960 + (x - 960) * 1.04, sy = y => 540 + (y - 540) * 1.04;  // the panel ends at scale 1.04
    const rows = [
      ['Routed to', 'gemini-2.5-flash', 430, '500 64px Geist', C.ink],
      ['Fallbacks', '2, silent', 590, '500 64px Geist', C.gold],
      ['Cost to you', '$0.00', 750, '500 80px "Geist Mono"', C.green]];
    const cols = [];
    rows.forEach(([lab, val, y, vf, vc], ri) => {
      c.fillStyle = `rgb(${ri * 2 + 1},0,0)`; c.font = '500 48px Geist'; c.fillText(lab, 330, y);
      c.fillStyle = `rgb(${ri * 2 + 2},0,0)`; c.font = vf; c.fillText(val, 800, y);
      cols[ri * 2 + 1] = C.muted; cols[ri * 2 + 2] = vc;
    });
    const d = c.getImageData(0, 0, W, H).data, R = rng(31), pts = [];
    for (let y = 360; y < 820; y += 5) for (let x = 300; x < 1700; x += 5) {
      const i = (y * W + x) * 4; if (d[i + 3] < 140) continue;
      const id = d[i]; const ring = R() > 0.42 ? 30 : 17;
      pts.push({ x: sx(x), y: sy(y), col: cols[id] || C.ink, ring, w: ring === 30 ? 1.6 + R() * 1.6 : -(2.0 + R() * 1.6),
        dl: R() * 0.35, jx: (R() - 0.5) * 2, jy: (R() - 0.5) * 2, ph: R() });
    }
    const ready = !document.fonts || (document.fonts.check('500 48px Geist') && document.fonts.check('500 80px "Geist Mono"'));
    if (ready) FLOCK.pts = pts;
    return pts;
  }
  function flockPos(p, T) {
    const dx = p.jx * 26 * easeOut(seg(T, 0, 0.6)), dy = p.jy * 26 * easeOut(seg(T, 0, 0.6)) + (p.ph - 0.5) * 10 * seg(T, 0, 0.6);
    const bx = p.x + dx - LOGO.x, by = p.y + dy - LOGO.y;
    const k = inOut(seg(T, 0.25 + p.dl, 2.2));
    const r = lerp(Math.hypot(bx, by), p.ring * LOGO.K, k), a = Math.atan2(by, bx) + p.w * k;
    return [LOGO.x + Math.cos(a) * r, LOGO.y + Math.sin(a) * r, k];
  }
  function flock(g, T, alpha) {
    if (T < 0 || T >= 2.2) return;
    const pts = flockPoints(), fade = clamp(T / 0.18, 0, 1) * (alpha == null ? 1 : alpha);
    pts.forEach(p => {
      const [x, y, k] = flockPos(p, T), [px, py] = flockPos(p, Math.max(0, T - 0.06));
      g.globalAlpha = fade * (0.35 + 0.4 * k); g.strokeStyle = p.col; g.lineWidth = lerp(2, 5, k);
      g.beginPath(); g.moveTo(px, py); g.lineTo(x, y); g.stroke();
      g.globalAlpha = fade; g.fillStyle = k > 0.85 ? C.ink2 : p.col; const s = lerp(4, 8, k); g.fillRect(x - s / 2, y - s / 2, s, s);
    });
    g.globalAlpha = 1;
  }
  window.NR = { C, rng, clamp, lerp, seg, easeOut, expoOut, expoIn, inOut, fmt, PROVIDERS, packets, flock, LOGO };
  window.EOS = window.NR; // the splash scene reads its helpers from EOS
})();

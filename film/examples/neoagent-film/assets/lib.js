// Shared helpers for the NeoAgent film (NeoLabs palette). Everything is a function of time.
(function () {
  const C = {
    ground: '#0e1511', panel: '#141c17', panel2: '#171f1a', ink: '#e0f0e0', ink2: '#ecefe5', muted: '#828c7c', soft: '#aeb7a6',
    green: '#7dbf86', gold: '#e1b052', line: 'rgba(224,240,224,0.12)', faint: 'rgba(224,240,224,0.06)',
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
  const fmt = n => Math.round(n).toLocaleString('en-US');
  // Rounded rectangle path.
  function rr(g, x, y, w, h, r) { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r); g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath(); }
  // A desktop window: panel, title bar, three dots; returns the content rect. Content must be clipped by the caller.
  function win(g, x, y, w, h, title) {
    rr(g, x, y, w, h, 14); g.fillStyle = C.panel; g.fill(); g.strokeStyle = C.line; g.lineWidth = 1.5; g.stroke();
    g.fillStyle = C.panel2; rr(g, x, y, w, 52, 14); g.fill(); g.fillRect(x, y + 30, w, 22);
    g.strokeStyle = C.line; g.beginPath(); g.moveTo(x, y + 52); g.lineTo(x + w, y + 52); g.stroke();
    [0, 1, 2].forEach(i => { g.fillStyle = 'rgba(224,240,224,0.18)'; g.beginPath(); g.arc(x + 26 + i * 22, y + 26, 6, 0, 6.283); g.fill(); });
    if (title) { g.fillStyle = C.muted; g.font = '500 24px "Geist Mono"'; g.textBaseline = 'middle'; g.fillText(title.toUpperCase(), x + 104, y + 27); }
    return { x: x, y: y + 52, w: w, h: h - 52 };
  }
  const api = { C, rng, clamp, lerp, seg, easeOut, expoOut, expoIn, inOut, fmt, rr, win };
  window.NL = api; window.EOS = api;
})();
// Arrow cursor at (x, y); press 0..1 shrinks it slightly.
(function () {
  function cursor(g, x, y, press) {
    const s = 1.5 * (1 - 0.12 * (press || 0));
    g.save(); g.translate(x, y); g.scale(s, s);
    g.beginPath(); g.moveTo(0, 0); g.lineTo(0, 30); g.lineTo(8, 23); g.lineTo(13.5, 35); g.lineTo(18, 33); g.lineTo(12.5, 21.5); g.lineTo(22, 21.5); g.closePath();
    g.fillStyle = '#ecefe5'; g.fill(); g.strokeStyle = '#0e1511'; g.lineWidth = 2; g.lineJoin = 'round'; g.stroke();
    g.restore();
  }
  // Piecewise cursor path: keys [[t, x, y], ...] with ease in-out between keys.
  function path(keys, t) {
    if (t <= keys[0][0]) return [keys[0][1], keys[0][2]];
    for (let i = 0; i < keys.length - 1; i++) {
      const a = keys[i], b = keys[i + 1];
      if (t <= b[0]) { const k = NL.inOut((t - a[0]) / (b[0] - a[0])); return [NL.lerp(a[1], b[1], k), NL.lerp(a[2], b[2], k)]; }
    }
    const l = keys[keys.length - 1]; return [l[1], l[2]];
  }
  // Click ripple.
  function ripple(g, x, y, t0, t, col) {
    const p = NL.seg(t, t0, t0 + 0.4); if (p <= 0 || p >= 1) return;
    g.strokeStyle = (col || 'rgba(236,239,229,') + (1 - p) + ')'; g.lineWidth = 3; g.beginPath(); g.arc(x, y, 8 + 44 * NL.expoOut(p), 0, 6.283); g.stroke();
  }
  Object.assign(NL, { cursor, path, ripple });
})();

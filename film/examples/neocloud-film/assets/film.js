// NeoCloud film helpers: file tiles, thumbnails, ciphertext. Everything seeded.
(function () {
  const { C, rng, clamp, lerp } = NL;
  const HEX = '0123456789abcdef';
  function hexRow(seed, n) { const r = rng(seed); let s = ''; for (let i = 0; i < n; i++) { s += HEX[Math.floor(r() * 16)]; if (i % 4 === 3) s += ' '; } return s; }
  function rr(g, x, y, w, h, r) { g.beginPath(); g.moveTo(x + r, y); g.arcTo(x + w, y, x + w, y + h, r); g.arcTo(x + w, y + h, x, y + h, r); g.arcTo(x, y + h, x, y, r); g.arcTo(x, y, x + w, y, r); g.closePath(); }
  // Procedural photo: sky / land bands with a horizon and a sun, seeded.
  function photo(g, x, y, w, h, seed) {
    const r = rng(seed * 7 + 3);
    const hz = y + h * (0.35 + r() * 0.35);
    const sky = [[46, 62, 58], [60, 74, 66], [78, 86, 70], [52, 58, 64]][Math.floor(r() * 4)];
    const land = [[34, 48, 38], [44, 52, 40], [30, 40, 42], [58, 54, 42]][Math.floor(r() * 4)];
    g.fillStyle = `rgb(${sky})`; g.fillRect(x, y, w, hz - y);
    g.fillStyle = `rgb(${land})`; g.fillRect(x, hz, w, y + h - hz);
    g.fillStyle = 'rgba(224,240,224,0.35)'; g.beginPath(); g.arc(x + w * (0.2 + r() * 0.6), y + h * (0.15 + r() * 0.15), Math.min(w, h) * 0.09, 0, 6.283); g.fill();
    g.fillStyle = 'rgba(14,21,17,0.35)';
    for (let k = 0; k < 3; k++) { const px = x + r() * w, pw = w * (0.1 + r() * 0.25); g.beginPath(); g.moveTo(px - pw, hz); g.lineTo(px, hz - h * (0.08 + r() * 0.2)); g.lineTo(px + pw, hz); g.fill(); }
  }
  // Noise thumbnail: what an overwritten (encrypted-by-ransomware) file looks like.
  function noiseTile(g, x, y, w, h, seed, t, gold) {
    const r = rng(seed * 13 + Math.floor(t * 30));
    const cs = Math.max(4, Math.floor(w / 9));
    for (let yy = 0; yy < h; yy += cs) for (let xx = 0; xx < w; xx += cs) {
      const v = r();
      g.fillStyle = gold ? `rgba(225,176,82,${0.08 + v * 0.45})` : `rgba(174,183,166,${0.05 + v * 0.3})`;
      g.fillRect(x + xx, y + yy, Math.min(cs, w - xx) - 1, Math.min(cs, h - yy) - 1);
    }
  }
  // Document page with text lines.
  function page(g, x, y, w, h, seed, ink) {
    const r = rng(seed * 5 + 1);
    g.fillStyle = '#1b241e'; g.fillRect(x, y, w, h);
    g.fillStyle = ink || 'rgba(174,183,166,0.35)';
    const lh = Math.max(4, h / 14);
    for (let k = 1; k < 12; k++) { const lw = w * (0.45 + r() * 0.45) * (k === 1 ? 0.6 : 1); g.fillRect(x + w * 0.1, y + k * lh, lw * 0.8, Math.max(2, lh * 0.32)); }
  }
  const KINDS = ['jpg', 'pdf', 'docx', 'xlsx', 'mp4', 'jpg', 'jpg', 'pdf'];
  const NAMES = ['IMG_4021.jpg', 'tax-2025.pdf', 'lease.pdf', 'budget.xlsx', 'wedding.mp4', 'IMG_4022.jpg', 'passport.pdf', 'thesis.docx',
    'IMG_3990.jpg', 'insurance.pdf', 'recipes.docx', 'school.pdf', 'IMG_4107.jpg', 'payslip-11.pdf', 'trip.mp4', 'notes.docx',
    'IMG_4110.jpg', 'contract.pdf', 'garden.jpg', 'invoices.xlsx', 'birth-cert.pdf', 'IMG_4200.jpg', 'quotes.docx', 'car.pdf'];
  // A file tile (thumbnail + name). state: 0 clean, 1 rewritten (gold noise).
  function tile(g, x, y, w, h, i, t, state, showName) {
    const kind = NAMES[i % NAMES.length].split('.').pop();
    const th = showName ? h - 34 : h;
    g.fillStyle = '#171f1a'; rr(g, x, y, w, h, 8); g.fill();
    g.save(); rr(g, x, y, w, th, 8); g.clip();
    if (state > 0.5) noiseTile(g, x, y, w, th, i, t, true);
    else if (kind === 'jpg' || kind === 'mp4') photo(g, x, y, w, th, i);
    else page(g, x + w * 0.18, y + th * 0.1, w * 0.64, th * 0.9, i);
    if (kind === 'mp4' && state <= 0.5) { g.fillStyle = 'rgba(224,240,224,0.7)'; g.beginPath(); g.moveTo(x + w / 2 - 9, y + th / 2 - 12); g.lineTo(x + w / 2 + 13, y + th / 2); g.lineTo(x + w / 2 - 9, y + th / 2 + 12); g.fill(); }
    g.restore();
    if (state > 0.5) { g.strokeStyle = 'rgba(225,176,82,0.7)'; g.lineWidth = 2; rr(g, x + 1, y + 1, w - 2, h - 2, 8); g.stroke(); }
    if (showName) {
      g.font = '500 17px "Geist Mono"'; g.textBaseline = 'middle';
      g.fillStyle = state > 0.5 ? '#e1b052' : '#aeb7a6';
      let nm = NAMES[i % NAMES.length]; if (state > 0.5) nm = scramble(nm, i, t);
      g.fillText(nm.length > 15 ? nm.slice(0, 14) + '…' : nm, x + 10, y + h - 17);
    }
  }
  function scramble(s, seed, t) { const r = rng(seed * 31 + Math.floor(t * 20)); return s.split('').map(ch => (ch === '.' ? '.' : HEX[Math.floor(r() * 16)])).join(''); }
  window.FILM = { hexRow, rr, photo, noiseTile, page, tile, scramble, NAMES, KINDS };
})();

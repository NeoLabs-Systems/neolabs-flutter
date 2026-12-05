// Bakes Natural Earth (public domain) into small JSON assets for the film.
const fs = require('fs'), path = require('path');
const base = path.join(__dirname, '../../../server/data/basemap');
const land110 = JSON.parse(fs.readFileSync(path.join(base, 'ne_110m_land.geojson')));
const land10 = JSON.parse(fs.readFileSync(path.join(base, 'ne_10m_land.geojson')));
const polys = gj => gj.features.flatMap(f => f.geometry.type === 'Polygon' ? [f.geometry.coordinates] : f.geometry.coordinates);
function inRing(x, y, r) { let c = false; for (let i = 0, j = r.length - 1; i < r.length; j = i++) { const [xi, yi] = r[i], [xj, yj] = r[j]; if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) c = !c; } return c; }
const P = polys(land110).map(p => { const xs = p[0].map(c => c[0]), ys = p[0].map(c => c[1]); return { p, b: [Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)] }; });
const dots = [];
for (let lat = -58; lat <= 78; lat += 1.1) {
  const step = 1.1 / Math.max(0.2, Math.cos(lat * Math.PI / 180));
  for (let lon = -180; lon < 180; lon += step) {
    if (P.some(({ p, b }) => lon >= b[0] && lon <= b[2] && lat >= b[1] && lat <= b[3] && inRing(lon, lat, p[0]) && !p.slice(1).some(h => inRing(lon, lat, h)))) dots.push([+lon.toFixed(2), +lat.toFixed(2)]);
  }
}
fs.writeFileSync(path.join(__dirname, '../assets/landdots.js'), 'window.LAND_DOTS=' + JSON.stringify(dots) + ';');
// Strait of Hormuz close-up.
const B = [54.0, 24.4, 58.6, 27.9];
const rings = [];
for (const p of polys(land10)) for (const r of p) {
  if (!r.some(([x, y]) => x >= B[0] - 1 && x <= B[2] + 1 && y >= B[1] - 1 && y <= B[3] + 1)) continue;
  let out = [], last = null;
  for (const [x, y] of r) { if (last && Math.hypot(x - last[0], y - last[1]) < 0.01) continue; out.push([+x.toFixed(3), +y.toFixed(3)]); last = [x, y]; }
  // Keep only the portion near the box (large continents): clip roughly by dropping far points.
  out = out.map(([x, y]) => [Math.min(B[2] + 2, Math.max(B[0] - 2, x)), Math.min(B[3] + 2, Math.max(B[1] - 2, y))]);
  out = out.filter((c, i) => i === 0 || c[0] !== out[i - 1][0] || c[1] !== out[i - 1][1]);
  if (out.length > 2) rings.push(out);
}
fs.writeFileSync(path.join(__dirname, '../assets/hormuz.js'), 'window.HORMUZ=' + JSON.stringify({ bbox: B, rings }) + ';');
console.log('dots', dots.length, 'rings', rings.length, rings.reduce((a, r) => a + r.length, 0));

// Shared helpers for NeoLabs films (palette from neolabs-flutter darkPalette). Everything is a function of time.
(function () {
  const D2R = Math.PI / 180;
  const C = {
    ground: '#0e1511', panel: '#141c17', ink: '#e0f0e0', muted: '#828c7c', soft: '#aeb7a6',
    green: '#7dbf86', gold: '#e1b052', line: 'rgba(224,240,224,0.10)',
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

  function fmt(n) { return Math.round(n).toLocaleString('en-US'); }

  window.NL = { C, rng, clamp, lerp, seg, easeOut, expoOut, expoIn, inOut, fmt };
})();

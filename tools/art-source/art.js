// Source drawings for US Air. render.mjs turns these into the PNG and WebP files in /art.
// Planes and markings are separate layers: 'base' draws the plane, 'generic' and 'historic' draw only the markings.
const ART = (() => {
  const S = 3, W = 360;
  function rng(seed) { let a = seed * 7919 + 13; return () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
  function sprite(w, h, draw) {
    const cv = document.createElement('canvas'); cv.width = w * S; cv.height = h * S;
    const c = cv.getContext('2d'); c.scale(S, S); c.translate(w / 2, h / 2); draw(c);
    const white = document.createElement('canvas'); white.width = cv.width; white.height = cv.height;
    const g = white.getContext('2d'); g.drawImage(cv, 0, 0); g.globalCompositeOperation = 'source-in'; g.fillStyle = '#fff'; g.fillRect(0, 0, cv.width, cv.height);
    return { cv, white };
  }
  const ell = (c, x, y, a, b, f) => { c.fillStyle = f; c.beginPath(); c.ellipse(x, y, a, b, 0, 0, 7); c.fill(); };
  const rr = (c, x, y, w, h, r, f) => { c.fillStyle = f; c.beginPath(); c.roundRect(x, y, w, h, r); c.fill(); };

  // A biplane seen from above, nose up
  function biplane(c, o) {
    const s = o.span, line = '#1d1a16', m = o.marks[layer];
    if (layer !== 'base') {
      m.mark(c, -s + 9, -8.5); m.mark(c, s - 9, -8.5);
      if (m.rudder) m.rudder.forEach((k, i) => { c.fillStyle = k; c.fillRect(-1.3, 18 + i * 3, 2.6, 3); });
      return;
    }
    const wing = (y, d, sp, dark) => {
      c.save(); c.beginPath(); c.roundRect(-sp, y, sp * 2, d, [5, 5, 4, 4]); c.lineWidth = 1.6; c.strokeStyle = line; c.stroke(); c.clip();
      o.paint(c, sp, y, d);
      c.fillStyle = 'rgba(0,0,0,.26)'; c.fillRect(-sp, y + d * .68, sp * 2, d * .32);
      c.fillStyle = 'rgba(255,255,255,.34)'; c.fillRect(-sp, y, sp * 2, 1.5);
      if (dark) { c.fillStyle = 'rgba(0,0,0,.34)'; c.fillRect(-sp, y, sp * 2, d); }
      c.restore();
    };
    wing(-4, 11, s * .92, true);
    c.save(); c.beginPath(); c.moveTo(-10, 23); c.quadraticCurveTo(-11, 16, 0, 15); c.quadraticCurveTo(11, 16, 10, 23); c.closePath(); c.strokeStyle = line; c.lineWidth = 1.5; c.stroke(); c.fillStyle = o.tail; c.fill(); c.restore();
    c.beginPath(); c.moveTo(-5, -19); c.quadraticCurveTo(-6.5, 2, -1.8, 24); c.lineTo(1.8, 24); c.quadraticCurveTo(6.5, 2, 5, -19); c.quadraticCurveTo(0, -25, -5, -19); c.closePath();
    c.strokeStyle = line; c.lineWidth = 1.6; c.stroke();
    const g = c.createLinearGradient(-6, 0, 6, 0); g.addColorStop(0, o.bodyHi); g.addColorStop(1, o.body); c.fillStyle = g; c.fill();
    c.save(); c.clip(); c.fillStyle = o.nose; c.fillRect(-8, -26, 16, 11); c.fillStyle = 'rgba(255,255,255,.3)'; c.fillRect(-4, -26, 2.5, 11); c.restore();
    wing(-14, 12, s, false);
    c.strokeStyle = '#111'; c.lineWidth = 1.5; c.beginPath(); c.moveTo(-2.5, -20); c.lineTo(-2.5, -13); c.moveTo(2.5, -20); c.lineTo(2.5, -13); c.stroke();
    ell(c, 0, 3.5, 3.6, 4.4, '#17130f'); ell(c, 0, 4, 2.3, 2.5, '#8a5a34');
    if (o.gunner) { ell(c, 0, 12, 3.4, 3.8, '#17130f'); ell(c, 0, 12, 2.1, 2.3, '#6d6a55'); c.fillStyle = '#111'; c.fillRect(-.8, 13, 1.6, 8); }
  }
  // Generic markings: blue stripes for the player's side, red for the enemy. No national insignia.
  const stripe = col => (c, x, y) => { c.fillStyle = '#fff'; c.fillRect(x - 3.6, y - 5.5, 7.2, 11.5); c.fillStyle = col; c.fillRect(x - 2.2, y - 5.5, 4.4, 11.5); };
  const own = stripe('#2563a8'), foe = stripe('#c4342a');
  const plain = (a, b) => (c, s, y, d) => { c.fillStyle = a; c.fillRect(-s, y, s * 2, d); c.fillStyle = b; for (let x = -s + 6; x < s; x += 7) c.fillRect(x, y, .8, d); };

  // Historic markings: 1918 roundels and crosses
  const roundel = (c, x, y) => { ell(c, x, y, 5.2, 5.2, '#c8322b'); ell(c, x, y, 3.7, 3.7, '#24508f'); ell(c, x, y, 1.9, 1.9, '#fff'); };
  const cross = (c, x, y) => { c.fillStyle = '#fff'; c.fillRect(x - 2.4, y - 5, 4.8, 10); c.fillRect(x - 5, y - 2.4, 10, 4.8); c.fillStyle = '#141414'; c.fillRect(x - 1.4, y - 5, 2.8, 10); c.fillRect(x - 5, y - 1.4, 10, 2.8); };
  const OURS = { generic: { mark: own }, historic: { mark: roundel, rudder: ['#fff', '#24508f', '#c8322b'] } };
  const THEIRS = { generic: { mark: foe }, historic: { mark: cross } };

  let layer;
  const balloonMark = c => {
    if (layer === 'historic') { c.translate(0, -8); c.scale(2.2, 2.2); cross(c, 0, 0); return; }
    c.beginPath(); c.ellipse(0, -4, 25, 53, 0, 0, 7); c.clip(); c.fillStyle = '#c4342a'; c.fillRect(-30, -16, 60, 11);
  };
  const sprites = l => { layer = l; return {
    player: sprite(66, 60, c => biplane(c, { span: 29, paint: plain('#d2b872', '#b2975a'), body: '#8d7a45', bodyHi: '#d8c68c', nose: '#2563a8', tail: '#2563a8', marks: OURS })),
    scout: sprite(60, 58, c => biplane(c, { span: 26, paint: plain('#8a93a1', '#6d7684'), body: '#5a6b52', bodyHi: '#8f9f7d', nose: '#c4452f', tail: '#7f8b9c', marks: THEIRS })),
    twoseater: sprite(86, 66, c => { c.scale(1.12, 1.12); biplane(c, { span: 36, paint: plain('#77808a', '#5c656f'), body: '#6e6a52', bodyHi: '#a39d7c', nose: '#3a3a36', tail: '#77808a', marks: THEIRS, gunner: true }); }),
    ace: sprite(92, 86, c => { c.scale(1.42, 1.42); biplane(c, { span: 30, paint: (k, s, y, d) => { k.fillStyle = '#3d4148'; k.fillRect(-s, y, s * 2, d); k.fillStyle = '#e0b22f'; k.fillRect(-9, y, 18, d); }, body: '#2c3036', bodyHi: '#6b727c', nose: '#e0b22f', tail: '#e0b22f', marks: THEIRS }); }),
    balloon: sprite(80, 128, c => {
      if (layer !== 'base') return balloonMark(c);
      c.fillStyle = '#6f6243'; [[-1], [1]].forEach(([d]) => { c.beginPath(); c.ellipse(d * 21, 42, 13, 17, d * -.5, 0, 7); c.fill(); }); ell(c, 0, 54, 8, 8, '#8c7b52');
      const g = c.createLinearGradient(-26, 0, 28, 0); g.addColorStop(0, '#e9d9a4'); g.addColorStop(.55, '#c0a866'); g.addColorStop(1, '#7d6a3e');
      c.beginPath(); c.ellipse(0, -4, 26, 54, 0, 0, 7); c.strokeStyle = '#2a2417'; c.lineWidth = 2; c.stroke(); c.fillStyle = g; c.fill(); c.save(); c.clip();
      c.strokeStyle = 'rgba(60,45,15,.35)'; c.lineWidth = 1; for (let y = -50; y < 50; y += 13) { c.beginPath(); c.ellipse(0, y, 28, 5, 0, 0, Math.PI); c.stroke(); } c.restore();
    }),
    nest: sprite(48, 48, c => { ell(c, 1, 2, 21, 20, 'rgba(30,20,8,.45)'); ell(c, 0, 0, 13, 13, '#3b2d1c'); for (let i = 0; i < 14; i++) { const a = i / 14 * 6.283; c.save(); c.rotate(a); rr(c, 11.5, -4.4, 7.5, 8.8, 3, '#2e2415'); rr(c, 12.2, -3.7, 6, 7.4, 2.6, i % 2 ? '#c7ae78' : '#b39a66'); c.fillStyle = 'rgba(255,255,255,.22)'; c.fillRect(13, -3, 1.4, 6); c.restore(); } }),
    flak: sprite(64, 64, c => { ell(c, 1, 2, 28, 27, 'rgba(30,20,8,.45)'); ell(c, 0, 0, 22, 22, '#4a3a25'); c.setLineDash([9, 3]); c.lineWidth = 6; c.strokeStyle = '#8a744a'; c.beginPath(); c.arc(0, 0, 23, 0, 7); c.stroke(); c.setLineDash([]); rr(c, 9, 6, 8, 6, 1, '#6b4a2a'); rr(c, -17, 5, 7, 8, 1, '#6b4a2a'); }),
    nestGun: sprite(14, 40, c => { rr(c, -2.6, 0, 5.2, 18, 2, '#191b1c'); rr(c, -1.5, 1, 1.4, 14, .5, '#6b7276'); ell(c, -.2, -4, 4.4, 4.6, '#58624c'); ell(c, -1.2, -5, 1.8, 1.8, '#83907a'); }),
    flakGun: sprite(26, 60, c => { rr(c, -11, -8, 4.5, 15, 2, '#2b2118'); rr(c, 6.5, -8, 4.5, 15, 2, '#2b2118'); rr(c, -7, -8, 14, 11, 2, '#59665a'); rr(c, -2.8, -4, 5.6, 31, 2, '#2c3335'); rr(c, -1.8, -3, 1.6, 28, 1, '#7f8a8c'); }),
    wreck: sprite(48, 48, c => { ell(c, 0, 0, 21, 19, 'rgba(24,16,8,.55)'); ell(c, 1, 1, 14, 12, '#1d1610'); ell(c, -2, -1, 8, 7, '#33271a'); for (let i = 0; i < 9; i++) { const a = i * 2.4; ell(c, Math.cos(a) * 17, Math.sin(a) * 15, 2, 1.6, '#6e5a38'); } }),
    soldier: sprite(12, 14, c => { c.fillStyle = '#2b2a18'; c.fillRect(1.8, -7, 1.3, 9); ell(c, 0, 1.4, 4, 3.4, '#6f6b3e'); ell(c, 0, 0, 3, 3, '#2d2c18'); ell(c, 0, 0, 2.5, 2.5, '#a9a463'); ell(c, -.7, -.7, 1, 1, '#d8d395'); }),
    dot: sprite(32, 32, c => ell(c, 0, 0, 15, 15, '#fff')),
    bullet: sprite(16, 16, c => { ell(c, 0, 0, 6.6, 6.6, '#3a0d0a'); ell(c, 0, 0, 5.2, 5.2, '#ff4a2e'); ell(c, 0, 0, 2.6, 2.6, '#fff3d0'); }),
    crate: sprite(30, 30, c => { rr(c, -12, -12, 24, 24, 3, '#1b2c40'); rr(c, -10.5, -10.5, 21, 21, 2, '#f4f1e6'); c.fillStyle = '#c8322b'; [-5, 0, 5].forEach(x => { c.beginPath(); c.moveTo(x - 1.6, 6); c.lineTo(x - 1.6, -3); c.lineTo(x, -7); c.lineTo(x + 1.6, -3); c.lineTo(x + 1.6, 6); c.fill(); }); }),
    repair: sprite(30, 30, c => { rr(c, -12, -12, 24, 24, 3, '#1b2c40'); rr(c, -10.5, -10.5, 21, 21, 2, '#f4f1e6'); c.fillStyle = '#24508f'; c.fillRect(-2.5, -7, 5, 14); c.fillRect(-7, -2.5, 14, 5); }),
    cloud: sprite(240, 130, c => { c.filter = 'blur(7px)'; [[-60, 10, 42, 24], [-15, -6, 50, 34], [40, 6, 48, 28], [75, 18, 26, 16]].forEach(a => ell(c, ...a, 'rgba(255,255,255,.85)')); })
  }; };

  // ---- Ground: painted one 480px tile at a time, further along = closer to the front
  const TH = 480;
  const mix = (a, b, t) => { const p = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)), A = p(a), B = p(b); return `rgb(${A.map((v, i) => Math.round(v + (B[i] - v) * t))})`; };
  // The mission can outlast the painted ground, so tiles LOOP_FROM..LAST repeat for ever
  const LOOP_FROM = 14, LAST = 16, LOOP = LAST - LOOP_FROM + 1;
  const mud = y => { const s = (a, b) => Math.min(1, Math.max(0, (y - a) / (b - a))); return s(900, 1700) * (1 - s(5200, 6100)); };
  function features(i) {
    const src = i > LAST ? LOOP_FROM + (i - LOOP_FROM) % LOOP : i;
    const r = rng(src + 40), out = [], y0 = i * TH;
    for (let k = 0; k < 7; k++) for (let q = 0; q < 3; q++) { const y = y0 + k * 70 + r() * 10, m = mud(y); if (r() > m * 1.15) out.push({ z: 0, x: q * 124 + r() * 14, y, k: 'field', c: ['#8ea04d', '#a9ac58', '#6f8f47', '#c2ae5e', '#7d9a50'][r() * 5 | 0], a: r() * 3.1, m, w: 112 + r() * 16, h: 62 + r() * 12 }); }
    for (let k = 0; k < 26; k++) { const x = r() * W, y = y0 + r() * TH, m = mud(y); if (r() < m) out.push({ z: 2, k: 'crater', x, y, r: 6 + r() * r() * 24, wet: r() < .3 }); else if (r() < .7) out.push({ z: 4, k: 'tree', x: r() < .5 ? x : (r() * 3 | 0) * 124 + r() * 10, y, r: 7 + r() * 7 }); }
    const m = mud(y0 + 200);
    if (m > .5) { out.push({ z: 3, k: 'trench', x: 0, y: y0 + 130 + r() * 60, s: r() * 9 }); out.push({ z: 3, k: 'wire', x: 0, y: y0 + 250 + r() * 40, s: r() * 9 }); }
    else for (let h = 0; h < 4; h++) out.push({ z: 5, k: 'house', x: 40 + r() * 280, y: y0 + 160 + r() * 120, a: (r() - .5) * .7, ruin: m > .15, w: 20 + r() * 12 });
    return out;
  }
  function paint(c, f) {
    const y = -f.y;
    if (f.k === 'field') { c.save(); c.globalAlpha = 1 - f.m * .8; rr(c, f.x, y - f.h, f.w, f.h, 3, f.c); c.clip(); c.translate(f.x + f.w / 2, y - f.h / 2); c.rotate(f.a); c.strokeStyle = 'rgba(40,50,10,.16)'; c.lineWidth = 2; for (let i = -80; i < 80; i += 7) { c.beginPath(); c.moveTo(i, -80); c.lineTo(i, 80); c.stroke(); } c.restore(); }
    else if (f.k === 'crater') { ell(c, f.x, y, f.r, f.r * .88, 'rgba(190,160,112,.55)'); ell(c, f.x + f.r * .08, y + f.r * .08, f.r * .8, f.r * .68, '#4f3d28'); ell(c, f.x + f.r * .16, y + f.r * .16, f.r * .56, f.r * .46, f.wet ? '#5f7780' : '#3b2d1d'); }
    else if (f.k === 'tree') { ell(c, f.x + 5, y + 7, f.r, f.r * .9, 'rgba(20,30,10,.35)'); ell(c, f.x, y, f.r, f.r * .95, '#3c5a2c'); ell(c, f.x - f.r * .25, y - f.r * .28, f.r * .62, f.r * .56, '#5b7f3b'); }
    else if (f.k === 'house') { c.save(); c.translate(f.x, y); c.rotate(f.a); c.fillStyle = 'rgba(20,20,10,.35)'; c.fillRect(-f.w / 2 + 6, -7, f.w, 24); if (f.ruin) { c.fillStyle = '#8d8069'; c.fillRect(-f.w / 2, -11, f.w, 22); c.fillStyle = '#4a3d2e'; c.fillRect(-f.w / 2 + 3, -8, f.w - 9, 14); } else { c.fillStyle = '#b5553a'; c.fillRect(-f.w / 2, -11, f.w, 11); c.fillStyle = '#8b3b28'; c.fillRect(-f.w / 2, 0, f.w, 11); c.fillStyle = '#d98a68'; c.fillRect(-f.w / 2, -1, f.w, 1.5); } c.restore(); }
    else { const zig = o => { c.beginPath(); for (let x = -20, n = 0; x <= W + 20; x += 24, n++) c.lineTo(x, y + o + (n % 2 ? 9 : -9) + Math.sin(x / 60 + f.s) * 16); c.stroke(); }; c.lineJoin = 'round';
      if (f.k === 'trench') { c.lineWidth = 17; c.strokeStyle = '#a88d5f'; zig(0); c.lineWidth = 10; c.strokeStyle = '#33271a'; zig(1); c.lineWidth = 3; c.strokeStyle = '#6b5434'; zig(3); }
      else { c.lineWidth = 1.2; c.strokeStyle = 'rgba(35,28,20,.75)'; zig(0); zig(5); c.setLineDash([2, 7]); c.lineWidth = 6; zig(2); c.setLineDash([]); } }
  }
  function tile(i) {
    const cv = document.createElement('canvas'); cv.width = W * 2; cv.height = TH * 2; const c = cv.getContext('2d'); c.scale(2, 2);
    const g = c.createLinearGradient(0, 0, 0, TH); for (let k = 0; k <= 4; k++) g.addColorStop(k / 4, mix('#7c9448', '#7d6442', mud(i * TH + TH * (1 - k / 4)))); c.fillStyle = g; c.fillRect(0, 0, W, TH);
    c.translate(0, (i + 1) * TH);                       // tile covers world y from i*TH up to (i+1)*TH
    [...features(i - 1), ...features(i), ...features(i + 1)].sort((a, b) => a.z - b.z).forEach(f => paint(c, f));
    return cv;
  }
  return { sprites, tile, MARKED: ['player', 'scout', 'twoseater', 'ace', 'balloon'], TILES: LAST + 2 };
})();

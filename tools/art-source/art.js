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
  const shape2 = (c, pts, fill) => { c.beginPath(); pts.forEach(p => c.lineTo(...p)); c.closePath(); c.lineJoin = 'round'; c.lineWidth = 1.6; c.strokeStyle = '#1d1a16'; c.stroke(); c.fillStyle = fill; c.fill(); };
  const own = stripe('#2563a8'), foe = stripe('#c4342a');
  const plain = (a, b) => (c, s, y, d) => { c.fillStyle = a; c.fillRect(-s, y, s * 2, d); c.fillStyle = b; for (let x = -s + 6; x < s; x += 7) c.fillRect(x, y, .8, d); };

  // Historic markings: 1918 roundels and crosses
  const roundel = (c, x, y) => { ell(c, x, y, 5.2, 5.2, '#c8322b'); ell(c, x, y, 3.7, 3.7, '#24508f'); ell(c, x, y, 1.9, 1.9, '#fff'); };
  const cross = (c, x, y) => { c.fillStyle = '#fff'; c.fillRect(x - 2.4, y - 5, 4.8, 10); c.fillRect(x - 5, y - 2.4, 10, 4.8); c.fillStyle = '#141414'; c.fillRect(x - 1.4, y - 5, 2.8, 10); c.fillRect(x - 5, y - 1.4, 10, 2.8); };
  const OURS = { generic: { mark: own }, historic: { mark: roundel, rudder: ['#fff', '#24508f', '#c8322b'] } };
  const THEIRS = { generic: { mark: foe }, historic: { mark: cross } };

  let layer;
  // A single-wing aircraft seen from above, nose up. engines are x positions; 0 means one engine in the nose.
  function monoplane(c, o) {
    const s = o.span, line = '#1d1a16', ch = o.chord, m = o.marks[layer], L = o.len;
    if (layer !== 'base') { m.mark(c, -s * .68, -4 + ch * .1); m.mark(c, s * .68, -4 + ch * .1); return; }
    const shape = (pts, fill) => { c.beginPath(); pts.forEach(p => p.length === 2 ? c.lineTo(...p) : c.quadraticCurveTo(...p)); c.closePath(); c.lineWidth = 1.7; c.lineJoin = 'round'; c.strokeStyle = line; c.stroke(); c.fillStyle = fill; c.fill(); };
    const wing = (y, sp, d, tip) => {
      const pts = [[0, y - d * .55], [sp * .86, y - d * .32], [sp, y - d * .28, sp, y], [sp, y + d * tip, sp * .84, y + d * tip], [0, y + d * .5], [-sp * .84, y + d * tip], [-sp, y + d * tip, -sp, y], [-sp, y - d * .28, -sp * .86, y - d * .32]];
      shape(pts, o.wing); c.save(); c.clip();
      c.fillStyle = 'rgba(255,255,255,.2)'; c.fillRect(-sp, y - d * .6, sp * 2, d * .3); c.fillStyle = 'rgba(0,0,0,.2)'; c.fillRect(-sp, y + d * .2, sp * 2, d * .5);
      c.strokeStyle = 'rgba(0,0,0,.22)'; c.lineWidth = .8; [.3, .55, .8].forEach(k => [-1, 1].forEach(q => { c.beginPath(); c.moveTo(q * sp * k, y - d); c.lineTo(q * sp * k, y + d); c.stroke(); })); c.restore();
    };
    if (o.gear) [-1, 1].forEach(q => { rr(c, q * s * .36 - 3, -15, 6, 17, 3, line); rr(c, q * s * .36 - 2, -14, 4, 15, 2, o.body); });
    if (o.booms) {   // two tail booms joined by the tailplane, as on the P-38
      shape([[-19, 21], [19, 21], [19, 27], [-19, 27]], o.wing);
      o.booms.forEach(x => shape([[x - 4.4, -14], [x, -21, x + 4.4, -14], [x + 3.4, 6], [x + 1.8, 28], [x - 1.8, 28], [x - 3.4, 6]], o.body));
    } else wing(L * .76, s * .36, ch * .55, .3);
    wing(-3, s, ch, .32);
    if (o.booms) o.booms.forEach(x => { shape([[x - 4.4, -13], [x, -21, x + 4.4, -13], [x + 3.8, 5], [x - 3.8, 5]], o.body); c.fillStyle = o.nose; c.fillRect(x - 3.6, -16, 7.2, 3.4); });
    o.engines.filter(x => x).forEach(x => { shape([[x - 5, -ch - 3], [x, -ch - 8, x + 5, -ch - 3], [x + 4, ch * .55], [x, ch * .8, x - 4, ch * .55]], o.body); c.fillStyle = o.nose; c.fillRect(x - 4.2, -ch - 4.2, 8.4, 3.6); });
    const w = o.wide || 5.4;
    shape([[-w * .7, -L + 3], [0, -L - 4, w * .7, -L + 3], [w * 1.15, -4, w * .85, 8], [1.5, L * .9], [-1.5, L * .9], [-w * .85, 8], [-w * 1.15, -4, -w * .7, -L + 3]], o.body);
    c.save(); c.clip(); c.fillStyle = 'rgba(255,255,255,.22)'; c.fillRect(-w, -L - 4, w * .7, L * 2); c.fillStyle = o.nose; c.fillRect(-w - 2, -L - 4, w * 2 + 4, o.engines[0] === 0 ? 8 : 5); c.restore();
    if (!o.booms) c.fillStyle = line, c.fillRect(-1, L * .58, 2, L * .36); if (!o.booms) c.fillStyle = o.tail, c.fillRect(-.7, L * .62, 1.4, L * .28);
    const g = o.glass || 11; rr(c, -3.1, -5, 6.2, g, 3, '#14202a'); rr(c, -2.2, -4, 4.4, g - 2, 2, '#7fb2c9'); c.fillStyle = 'rgba(255,255,255,.65)'; c.fillRect(-1.5, -3.4, 1.2, g - 4); c.fillStyle = '#22313c'; c.fillRect(-2.2, g * .3 - 4, 4.4, .9);
    if (o.gunner) { ell(c, 0, g + 1, 3, 3, '#14202a'); c.fillStyle = '#111'; c.fillRect(-.8, g + 1, 1.6, 8); }
  }
  // A jet seen from above, nose up. sweep is how far the wingtips are swept back.
  function jet(c, o) {
    const s = o.span, L = o.len, line = '#1d1a16', m = o.marks[layer];
    if (layer !== 'base') { m.mark(c, -s * .66, -5 + o.sweep * .66 + o.chord * .4); m.mark(c, s * .66, -5 + o.sweep * .66 + o.chord * .4); return; }
    const shape = (pts, fill) => { c.beginPath(); pts.forEach(p => p.length === 2 ? c.lineTo(...p) : c.quadraticCurveTo(...p)); c.closePath(); c.lineWidth = 1.7; c.lineJoin = 'round'; c.strokeStyle = line; c.stroke(); c.fillStyle = fill; c.fill(); };
    const wing = (y, sp, sw, d) => {
      shape([[0, y - d * .2], [sp, y + sw], [sp, y + sw + d * .5], [0, y + d], [-sp, y + sw + d * .5], [-sp, y + sw]], o.wing); c.save(); c.clip();
      c.strokeStyle = 'rgba(255,255,255,.45)'; c.lineWidth = 2.4; c.beginPath(); c.moveTo(-sp, y + sw + 1); c.lineTo(0, y - d * .2 + 1); c.lineTo(sp, y + sw + 1); c.stroke();
      c.strokeStyle = 'rgba(0,0,0,.24)'; c.lineWidth = d * .4; c.beginPath(); c.moveTo(-sp, y + sw + d * .5); c.lineTo(0, y + d); c.lineTo(sp, y + sw + d * .5); c.stroke(); c.restore();
    };
    wing(-7, s, o.sweep, o.chord);
    if (o.tanks) [-1, 1].forEach(q => { rr(c, q * s - 2.6, -10 + o.sweep, 5.2, 21, 2.6, line); rr(c, q * s - 1.7, -9 + o.sweep, 3.4, 19, 1.7, o.body); });
    wing(L * .66, s * .4, o.sweep * .4, o.chord * .5);
    const w = o.wide || 5;
    shape([[-w * .62, -L], [w * .62, -L], [w * 1.2, -L * .5, w, 2], [w * .6, L], [-w * .6, L], [-w, 2], [-w * 1.2, -L * .5, -w * .62, -L]], o.body);
    c.save(); c.clip(); c.fillStyle = 'rgba(255,255,255,.3)'; c.fillRect(-w * .8, -L, w * .6, L * 2); c.fillStyle = o.nose; c.fillRect(-w - 2, -L + 3, w * 2 + 4, 4); c.fillStyle = '#2a2622'; c.fillRect(-w, L - 3.5, w * 2, 4); c.restore();
    ell(c, 0, -L + .8, w * .52, 1.7, '#14181b');   // the air intake
    c.fillStyle = line; c.fillRect(-1.1, L * .4, 2.2, L * .52); c.fillStyle = o.tail; c.fillRect(-.7, L * .44, 1.4, L * .44);
    rr(c, -2.9, -L * .52, 5.8, 11, 2.9, '#14202a'); rr(c, -2, -L * .52 + 1, 4, 9, 2, '#7fb2c9'); c.fillStyle = 'rgba(255,255,255,.65)'; c.fillRect(-1.3, -L * .52 + 2, 1.1, 6);
  }
  // Ships from above, bow up
  function hull(c, w, h, deck, side) {
    c.beginPath(); c.moveTo(0, -h / 2); c.quadraticCurveTo(w * .5, -h * .28, w / 2, -h * .08); c.lineTo(w * .44, h * .42); c.quadraticCurveTo(0, h * .54, -w * .44, h * .42); c.lineTo(-w / 2, -h * .08); c.quadraticCurveTo(-w * .5, -h * .28, 0, -h / 2); c.closePath();
    c.lineWidth = 4; c.strokeStyle = '#1b2226'; c.stroke(); c.lineWidth = 2; c.strokeStyle = side; c.stroke(); c.fillStyle = deck; c.fill();
  }
  const turret = (c, y, up, k = 1) => { c.fillStyle = '#20282c'; [-3, 0, 3].forEach(x => c.fillRect(x * k - .8, up ? y - 17 * k : y, 1.6, 17 * k)); rr(c, -7 * k, y - 6 * k, 14 * k, 12 * k, 3, '#20282c'); rr(c, -6 * k, y - 5 * k, 12 * k, 10 * k, 2.5, '#8c979c'); rr(c, -6 * k, y - 5 * k, 12 * k, 4 * k, 2, '#a7b1b5'); };
  const US = { generic: { mark: own }, historic: { mark: (c, x, y) => { ell(c, x, y, 5.6, 5.6, '#1f3f73'); c.fillStyle = '#fff'; c.beginPath(); for (let i = 0; i < 10; i++) { const a = i * Math.PI / 5 - Math.PI / 2, q = i % 2 ? 2 : 5.2; c.lineTo(x + Math.cos(a) * q, y + Math.sin(a) * q); } c.fill(); } } };
  const JAPAN = { generic: { mark: foe }, historic: { mark: (c, x, y) => ell(c, x, y, 5.2, 5.2, '#c0272d') } };
  const GERMAN = { generic: { mark: foe }, historic: { mark: cross } };
  const star = (c, x, y) => { c.fillStyle = '#fff'; ell(c, x, y, 5.6, 5.6, '#fff'); c.fillStyle = '#c0272d'; c.beginPath(); for (let i = 0; i < 10; i++) { const a = i * Math.PI / 5 - Math.PI / 2, q = i % 2 ? 2 : 5; c.lineTo(x + Math.cos(a) * q, y + Math.sin(a) * q); } c.fill(); };
  const SOVIET = { generic: { mark: foe }, historic: { mark: star } };
  // Black and white stripes painted on Allied planes for the Normandy landings
  const bands = c => [0, 1, 2, 3, 4].forEach(i => { c.fillStyle = i % 2 ? '#1c1c1c' : '#f3f1ea'; [-1, 1].forEach(q => c.fillRect(q * (11 + i * 2.2) - 1.1, -9, 2.2, 14)); });
  const STRIPED = { generic: { mark: own }, historic: { mark: (c, x, y) => { if (x < 0) bands(c); US.historic.mark(c, x, y); } } };
  // Gun turrets along a bomber's back
  const turretDots = (c, ys) => { if (layer === 'base') ys.forEach(y => { ell(c, 0, y, 3.6, 3.6, '#14202a'); ell(c, 0, y, 2.5, 2.5, '#7fb2c9'); }); };
  const balloonMark = c => {
    if (layer === 'historic') { c.translate(0, -8); c.scale(2.2, 2.2); cross(c, 0, 0); return; }
    c.beginPath(); c.ellipse(0, -4, 25, 53, 0, 0, 7); c.clip(); c.fillStyle = '#c4342a'; c.fillRect(-30, -16, 60, 11);
  };
  const sprites = l => { layer = l; return {
    player: sprite(66, 60, c => biplane(c, { span: 29, paint: plain('#d2b872', '#b2975a'), body: '#8d7a45', bodyHi: '#d8c68c', nose: '#2563a8', tail: '#2563a8', marks: OURS })),
    scout: sprite(60, 58, c => biplane(c, { span: 26, paint: plain('#8a93a1', '#6d7684'), body: '#5a6b52', bodyHi: '#8f9f7d', nose: '#c4452f', tail: '#7f8b9c', marks: THEIRS })),
    wingman: sprite(66, 60, c => biplane(c, { span: 29, paint: plain('#c9cdb8', '#a5a98f'), body: '#7d8468', bodyHi: '#cfd4bd', nose: '#f1ead2', tail: '#f1ead2', marks: OURS })),
    dh4: sprite(84, 70, c => { c.scale(1.14, 1.14); biplane(c, { span: 34, paint: plain('#8f8a55', '#747044'), body: '#665f38', bodyHi: '#aaa36c', nose: '#2563a8', tail: '#2563a8', marks: OURS, gunner: true }); }),
    bomber: sprite(100, 76, c => { c.scale(1.26, 1.26); biplane(c, { span: 38, paint: plain('#a9b3ae', '#87918d'), body: '#6c7672', bodyHi: '#c0c9c4', nose: '#d9a83a', tail: '#d9a83a', marks: OURS, gunner: true }); }),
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
    p40: sprite(72, 68, c => monoplane(c, { span: 31, chord: 13, len: 24, engines: [0], wing: '#75794c', body: '#7f8353', nose: '#c4452f', tail: '#5d613b', marks: US })),
    p400: sprite(72, 68, c => monoplane(c, { span: 30, chord: 12, len: 24, engines: [0], wing: '#66744f', body: '#8a7a55', nose: '#f1ead2', tail: '#5b5238', marks: US, glass: 13 })),
    b26: sprite(120, 100, c => { c.scale(1.2, 1.2); monoplane(c, { span: 45, chord: 14, len: 33, wide: 7.4, engines: [-17, 17], wing: '#73774c', body: '#83875a', nose: '#b9cbd2', tail: '#5d613b', marks: US, gunner: true }); }),
    zero: sprite(66, 60, c => monoplane(c, { span: 28, chord: 12, len: 20, engines: [0], wing: '#b9bfae', body: '#cdd2c1', nose: '#23272b', tail: '#8f9686', marks: JAPAN, glass: 13 })),
    val: sprite(80, 68, c => monoplane(c, { span: 34, chord: 14, len: 23, engines: [0], wing: '#a3a893', body: '#b9bda9', nose: '#23272b', tail: '#c4452f', marks: JAPAN, gear: true, glass: 15 })),
    kate: sprite(90, 72, c => { c.scale(1.08, 1.08); monoplane(c, { span: 38, chord: 14, len: 25, engines: [0], wing: '#5f7050', body: '#71825f', nose: '#23272b', tail: '#4c5a40', marks: JAPAN, gunner: true, glass: 16 }); }),
    b17: sprite(104, 88, c => { c.scale(1.06, 1.06); monoplane(c, { span: 45, chord: 14, len: 33, wide: 6.2, engines: [-28, -14.5, 14.5, 28], wing: '#6f7550', body: '#80865c', nose: '#b9cbd2', tail: '#5d613b', marks: US }); turretDots(c, [-15, 14, 27]); }),
    p51: sprite(74, 68, c => monoplane(c, { span: 31, chord: 13, len: 25, engines: [0], wing: '#b3bcc0', body: '#ccd4d7', nose: '#2563a8', tail: '#97a2a7', marks: US, glass: 10 })),
    p47: sprite(82, 74, c => { c.scale(1.06, 1.06); monoplane(c, { span: 34, chord: 16, len: 26, wide: 7.4, engines: [0], wing: '#6b7350', body: '#7e865f', nose: '#f1ead2', tail: '#575d3d', marks: STRIPED, glass: 11 }); }),
    p38: sprite(88, 70, c => monoplane(c, { span: 39, chord: 12, len: 14, wide: 4.6, engines: [], booms: [-13, 13], wing: '#a9b3b7', body: '#c4cdd1', nose: '#2563a8', tail: '#8f9a9f', marks: US, glass: 9 })),
    bf109: sprite(64, 60, c => monoplane(c, { span: 27, chord: 11, len: 22, engines: [0], wing: '#7b8790', body: '#93a0a8', nose: '#d9a83a', tail: '#5c676f', marks: GERMAN, glass: 9 })),
    fw190: sprite(66, 62, c => monoplane(c, { span: 28, chord: 13, len: 22, wide: 6.6, engines: [0], wing: '#6d7466', body: '#858d7c', nose: '#c4452f', tail: '#525849', marks: GERMAN, glass: 9 })),
    me110: sprite(92, 72, c => { c.scale(1.08, 1.08); monoplane(c, { span: 39, chord: 13, len: 27, engines: [-14, 14], wing: '#68737b', body: '#808c94', nose: '#2c3236', tail: '#4e585f', marks: GERMAN, gunner: true, glass: 15 }); }),
    c54: sprite(116, 96, c => { c.scale(1.12, 1.12); monoplane(c, { span: 47, chord: 13, len: 34, wide: 7, engines: [-29, -15, 15, 29], wing: '#aeb7ba', body: '#cdd5d7', nose: '#2563a8', tail: '#97a2a7', marks: US, glass: 6 }); }),
    c119: sprite(116, 84, c => { c.scale(1.14, 1.14); monoplane(c, { span: 46, chord: 13, len: 19, wide: 8.4, engines: [], booms: [-16, 16], wing: '#aab3b5', body: '#c6cecf', nose: '#d9a83a', tail: '#8f9a9f', marks: US, glass: 6 }); }),
    t6: sprite(72, 64, c => monoplane(c, { span: 30, chord: 12, len: 21, engines: [0], wing: '#c9a63e', body: '#dcbb55', nose: '#4a5157', tail: '#a98a30', marks: US, glass: 16 })),
    yak: sprite(62, 58, c => monoplane(c, { span: 26, chord: 11, len: 21, engines: [0], wing: '#7d8a83', body: '#94a19a', nose: '#c4452f', tail: '#c4452f', marks: SOVIET, glass: 9 })),
    f86: sprite(70, 76, c => { c.translate(0, -2); jet(c, { span: 29, len: 28, sweep: 17, chord: 14, wide: 5.6, wing: '#b9c2c6', body: '#d5dcdf', nose: '#d9a83a', tail: '#d9a83a', marks: US }); }),
    mig15: sprite(64, 66, c => { c.translate(0, -2); jet(c, { span: 26, len: 23, sweep: 18, chord: 13, wide: 6, wing: '#8f9896', body: '#a8b1ae', nose: '#c4342a', tail: '#c4342a', marks: SOVIET }); }),
    f84: sprite(76, 72, c => jet(c, { span: 30, len: 28, sweep: 3, chord: 13, wide: 5.6, wing: '#aeb7ba', body: '#c8d0d3', nose: '#2563a8', tail: '#2563a8', marks: US, tanks: true })),
    u2: sprite(132, 84, c => jet(c, { span: 62, len: 33, sweep: 2, chord: 11, wide: 4.6, wing: '#3b4a5e', body: '#50627a', nose: '#d9a83a', tail: '#2563a8', marks: US })),
    rf101: sprite(68, 88, c => { c.translate(0, -2); jet(c, { span: 27, len: 36, sweep: 14, chord: 15, wide: 6.4, wing: '#a7b0b3', body: '#c6ced1', nose: '#d9a83a', tail: '#2563a8', marks: US }); }),
    f104: sprite(48, 78, c => jet(c, { span: 17, len: 34, sweep: 3, chord: 9, wide: 4.8, wing: '#eef1f2', body: '#cfd6d9', nose: '#c4342a', tail: '#c4342a', marks: US })),
    // The Blackbird has its own shape: a long flat nose, round engines and a wide triangle of wing
    sr71: sprite(80, 120, c => {
      if (layer !== 'base') { US[layer].mark(c, -14, 20); US[layer].mark(c, 14, 20); return; }
      const line = '#0c0e11', shape = (pts, fill) => { c.beginPath(); pts.forEach(p => p.length === 2 ? c.lineTo(...p) : c.quadraticCurveTo(...p)); c.closePath(); c.lineWidth = 1.7; c.lineJoin = 'round'; c.strokeStyle = line; c.stroke(); c.fillStyle = fill; c.fill(); };
      shape([[0, -4], [34, 30], [33, 36], [16, 40], [0, 44], [-16, 40], [-33, 36], [-34, 30]], '#343b44');
      [-1, 1].forEach(q => { const x = q * 21; shape([[x - 5, 0], [x, -14], [x + 5, 0], [x + 5.4, 30], [x + 3.6, 44], [x - 3.6, 44], [x - 5.4, 30]], '#454e59'); c.fillStyle = 'rgba(255,255,255,.16)'; c.fillRect(x - 3.6, 0, 2.6, 36); c.fillStyle = '#d9772a'; c.fillRect(x - 3, 41.5, 6, 2.6); shape([[x - 1, 26], [x + 1, 26], [x + 1.6, 42], [x - 1.6, 42]], '#5b6673'); });
      shape([[0, -57], [3.4, -44, 7.4, -28], [8.4, -6], [6, 24], [2, 48], [-2, 48], [-6, 24], [-8.4, -6], [-7.4, -28], [-3.4, -44, 0, -57]], '#3d4550');
      c.fillStyle = 'rgba(255,255,255,.18)'; c.beginPath(); c.moveTo(0, -55); c.lineTo(-6, -26); c.lineTo(-5, 22); c.lineTo(-1.4, 40); c.lineTo(-1.4, -40); c.fill();
      [-39, -29].forEach(y => { rr(c, -2.8, y, 5.6, 8, 2.4, line); rr(c, -1.9, y + 1, 3.8, 6, 1.8, '#7fb2c9'); });
    }),
    radar: sprite(52, 52, c => { ell(c, 2, 3, 22, 21, 'rgba(20,25,20,.4)'); ell(c, 0, 0, 20, 20, '#1d1a16'); ell(c, 0, 0, 18.5, 18.5, '#8a8f7c'); ell(c, 0, 0, 13, 13, '#6f7566'); [0, 1, 2, 3].forEach(i => { c.save(); c.rotate(i * Math.PI / 2 + .78); rr(c, 13, -3, 9, 6, 1, '#1d1a16'); rr(c, 14, -2, 7, 4, 1, '#59604f'); c.restore(); }); }),
    radarGun: sprite(48, 28, c => { rr(c, -20, -4, 40, 8, 4, '#1d1a16'); rr(c, -18.5, -2.8, 37, 5.6, 2.8, '#d5dbd6'); c.fillStyle = '#7d8780'; for (let x = -15; x < 17; x += 6) c.fillRect(x, -2.8, 1.4, 5.6); ell(c, 0, 0, 5, 5, '#1d1a16'); ell(c, 0, 0, 3.6, 3.6, '#c4342a'); }),
    sam: sprite(26, 60, c => { shape2(c, [[-3, -20], [0, -28], [3, -20], [3, 18], [-3, 18]], '#e8ebe9'); shape2(c, [[-3, 4], [-10, 14], [-3, 14]], '#c4342a'); shape2(c, [[3, 4], [10, 14], [3, 14]], '#c4342a'); ell(c, 0, 22, 3.6, 6, '#ffb03a'); ell(c, 0, 21, 2, 3.6, '#fff3c4'); }),
    // Targets for the cameras: a launch pad, a bomber base, and missiles hidden under the Cuban palms
    pad: sprite(100, 100, c => { ell(c, 2, 3, 41, 40, 'rgba(20,25,20,.35)'); ell(c, 0, 0, 40, 40, '#777a70'); ell(c, 0, 0, 37, 37, '#a9aa9c'); c.strokeStyle = '#6f7268'; c.lineWidth = 5; [0, 1, 2].forEach(i => { const a = i * 2.094 + .5; c.beginPath(); c.moveTo(0, 0); c.lineTo(Math.cos(a) * 37, Math.sin(a) * 37); c.stroke(); }); ell(c, 0, 0, 15, 15, '#55584f'); ell(c, 0, 0, 12, 12, '#3a3c36'); ell(c, 9, 12, 7, 20, 'rgba(10,12,10,.35)'); ell(c, 0, 0, 6.6, 6.6, '#1d1a16'); ell(c, 0, 0, 5.4, 5.4, '#eef0ec'); ell(c, 0, 0, 2.4, 2.4, '#c4342a'); [[-27, -16], [24, -22], [-14, 27]].forEach(([x, y]) => { rr(c, x - 6, y - 4, 12, 8, 1, '#1d1a16'); rr(c, x - 5, y - 3, 10, 6, 1, '#8b3b28'); }); }),
    airbase: sprite(110, 100, c => { rr(c, -48, -40, 96, 80, 4, '#6f7268'); rr(c, -46, -38, 92, 76, 3, '#a3a598'); c.fillStyle = '#8b8d82'; c.fillRect(-46, -5, 92, 10); c.fillStyle = '#fff'; for (let x = -42; x < 44; x += 12) c.fillRect(x, -.8, 7, 1.6); [[-30, -23], [0, -23], [30, -23], [-15, 23], [18, 23]].forEach(([x, y]) => { c.save(); c.translate(x + 2, y + 3); c.scale(.36, .36); c.fillStyle = 'rgba(10,12,10,.3)'; c.beginPath(); [[0, -34], [5, -8], [34, 14], [34, 20], [5, 10], [3, 30], [-3, 30], [-5, 10], [-34, 20], [-34, 14], [-5, -8]].forEach(p => c.lineTo(...p)); c.fill(); c.translate(-5, -8); shape2(c, [[0, -34], [5, -8], [34, 14], [34, 20], [5, 10], [3, 30], [-3, 30], [-5, 10], [-34, 20], [-34, 14], [-5, -8]], '#dfe4e2'); c.restore(); }); }),
    site: sprite(110, 92, c => { ell(c, 0, 2, 50, 40, 'rgba(150,104,66,.95)'); ell(c, -3, 0, 42, 32, '#b98457'); [[-20, -14, -.25], [16, -10, .2], [-2, 16, -.08]].forEach(([x, y, a]) => { c.save(); c.translate(x, y); c.rotate(a); c.fillStyle = 'rgba(40,24,10,.35)'; c.fillRect(-17, -2, 40, 11); rr(c, -20, -5, 40, 10, 2, '#1d1a16'); rr(c, -19, -4, 38, 8, 1.5, '#59664a'); rr(c, -17, -2.6, 32, 5.2, 2.6, '#e8ebe2'); shape2(c, [[15, -2.6], [21, 0], [15, 2.6]], '#c4342a'); c.restore(); }); [[-36, 8], [34, 14], [30, -24]].forEach(([x, y]) => { rr(c, x - 7, y - 5, 14, 10, 1, '#1d1a16'); rr(c, x - 6, y - 4, 12, 8, 1, '#8b9a68'); c.fillStyle = '#5d6a41'; c.fillRect(x - 6, y - .7, 12, 1.4); }); }),
    storm: sprite(110, 96, c => { c.filter = 'blur(3px)'; [[-20, 6, 26, 20], [16, 8, 30, 22], [-4, -12, 30, 20], [22, -8, 18, 14]].forEach(a => ell(c, ...a, '#39424e')); [[-18, -2, 20, 13], [12, -2, 22, 14], [-4, -16, 20, 12]].forEach(a => ell(c, ...a, '#6b7683')); c.filter = 'none'; c.beginPath(); [[4, -12], [-9, 8], [0, 8], [-6, 26], [13, 2], [4, 2], [12, -12]].forEach(p => c.lineTo(...p)); c.closePath(); c.fillStyle = '#ffd94a'; c.strokeStyle = '#1d1a16'; c.lineWidth = 1.6; c.stroke(); c.fill(); }),
    f105: sprite(66, 100, c => { c.translate(0, -2); jet(c, { span: 27, len: 43, sweep: 16, chord: 13, wide: 6, wing: '#6f7a4c', body: '#84905c', nose: '#d9a83a', tail: '#b98a4a', marks: US }); }),
    f4: sprite(76, 94, c => { c.translate(0, -2); [-1, 1].forEach(q => { if (layer === 'base') { rr(c, q * 8.6 - 4, -16, 8, 42, 3, '#1d1a16'); rr(c, q * 8.6 - 2.8, -15, 5.6, 40, 2, '#5f6b45'); c.fillStyle = '#d9772a'; c.fillRect(q * 8.6 - 2.4, 23, 4.8, 2.6); } }); jet(c, { span: 31, len: 39, sweep: 17, chord: 21, wide: 6.2, wing: '#77824f', body: '#8f9a66', nose: '#d9a83a', tail: '#b98a4a', marks: US }); if (layer === 'base') { rr(c, -2.4, -9, 4.8, 8, 2.4, '#14202a'); rr(c, -1.6, -8, 3.2, 6, 1.6, '#7fb2c9'); } }),
    mig21: sprite(56, 76, c => {
      const L = 31; if (layer !== 'base') { SOVIET[layer].mark(c, -12, 12); SOVIET[layer].mark(c, 12, 12); return; }
      shape2(c, [[0, -8], [22, 17], [22, 21], [0, 20], [-22, 21], [-22, 17]], '#a3aca9'); shape2(c, [[0, 20], [10, 29], [10, 32], [-10, 32], [-10, 29]], '#a3aca9');
      shape2(c, [[-3.4, -L + 4], [3.4, -L + 4], [5.2, -8], [5, 14], [3.4, L], [-3.4, L], [-5, 14], [-5.2, -8]], '#c4ccc9'); shape2(c, [[-2, -L + 4], [0, -L - 3], [2, -L + 4]], '#3b4044'); c.fillStyle = '#c4342a'; c.fillRect(-3.8, -L + 7, 7.6, 3.4); c.fillStyle = '#2a2622'; c.fillRect(-3.2, L - 3, 6.4, 3.4); c.fillStyle = '#c4342a'; c.fillRect(-.8, 12, 1.6, 15); rr(c, -2.6, -18, 5.2, 10, 2.6, '#14202a'); rr(c, -1.7, -17, 3.4, 8, 1.7, '#7fb2c9');
    }),
    c130: sprite(120, 96, c => { c.scale(1.12, 1.12); monoplane(c, { span: 49, chord: 13, len: 33, wide: 8.6, engines: [-30, -15.5, 15.5, 30], wing: '#6c764a', body: '#828d5b', nose: '#3a3f33', tail: '#5d613b', marks: US, glass: 6 }); }),
    b52: sprite(150, 130, c => { c.translate(0, -2); if (layer === 'base') [[-44, 19], [-24, 6], [24, 6], [44, 19]].forEach(([x, y]) => { rr(c, x - 5, y - 11, 10, 17, 4, '#1d1a16'); rr(c, x - 3.8, y - 10, 7.6, 15, 3, '#5c6570'); }); jet(c, { span: 68, len: 57, sweep: 37, chord: 19, wide: 6.4, wing: '#59626d', body: '#6e7883', nose: '#d9a83a', tail: '#2563a8', marks: US }); }),
    // Helicopters are drawn without rotors, which view.gd spins
    hh53: sprite(56, 100, c => { const o = '#6f7a4c', g = '#8a9662'; if (layer !== 'base') return; shape2(c, [[-2.4, 14], [2.4, 14], [1.6, 44], [-1.6, 44]], o); shape2(c, [[-11, 36], [1, 36], [1, 41], [-11, 41]], o); rr(c, -14, -8, 28, 15, 6, '#1d1a16'); rr(c, -12.8, -7, 25.6, 13, 5, '#5d683f'); rr(c, -8.5, -34, 17, 56, 7.5, '#1d1a16'); rr(c, -7.2, -32.8, 14.4, 53.6, 6.6, g); c.fillStyle = 'rgba(255,255,255,.2)'; c.fillRect(-5.6, -28, 3, 46); rr(c, -5.6, -32, 11.2, 8, 4, '#14202a'); rr(c, -4.6, -31, 9.2, 5.6, 3, '#7fb2c9'); rr(c, -4.6, -10, 9.2, 18, 3, o); rr(c, 8, -16, 6, 3, 1, '#1d1a16'); c.fillStyle = '#fff'; c.fillRect(-7, 11, 14, 4); c.fillStyle = '#2563a8'; c.fillRect(-7, 12, 14, 2); }),
    huey: sprite(36, 66, c => { if (layer !== 'base') return; shape2(c, [[-1.8, 6], [1.8, 6], [1.1, 28], [-1.1, 28]], '#5f6b45'); shape2(c, [[-6, 21], [6, 21], [6, 24], [-6, 24]], '#5f6b45'); [-1, 1].forEach(q => rr(c, q * 7.4 - 1, -17, 2, 24, 1, '#1d1a16')); rr(c, -6.2, -21, 12.4, 30, 5.6, '#1d1a16'); rr(c, -5.1, -20, 10.2, 28, 5, '#77824f'); rr(c, -4, -19, 8, 6.4, 3, '#14202a'); rr(c, -3.2, -18.2, 6.4, 4.6, 2, '#7fb2c9'); c.fillStyle = '#fff'; c.fillRect(-5, 2, 10, 2.6); }),
    // A missile battery: launchers around a radar van
    samsite: sprite(104, 100, c => { ell(c, 2, 3, 44, 41, 'rgba(20,25,10,.4)'); ell(c, 0, 0, 43, 40, '#8f7f52'); ell(c, -2, -2, 36, 32, '#a59563'); [0, 1, 2, 3, 4].forEach(i => { const a = i * 1.2566 - 1.57; c.save(); c.translate(Math.cos(a) * 29, Math.sin(a) * 26); c.rotate(a + 1.57); ell(c, 0, 1, 8, 8, '#6d6040'); rr(c, -2.8, -12, 5.6, 22, 2.8, '#1d1a16'); rr(c, -1.8, -11, 3.6, 20, 1.8, '#e8ebe9'); c.fillStyle = '#c4342a'; c.fillRect(-1.8, -11, 3.6, 4); c.restore(); }); rr(c, -9, -8, 18, 16, 2, '#1d1a16'); rr(c, -7.8, -6.8, 15.6, 13.6, 1.5, '#66714a'); }),
    shrike: sprite(16, 44, c => { shape2(c, [[-2, -14], [0, -20], [2, -14], [2, 15], [-2, 15]], '#f1f3f2'); shape2(c, [[-2, -3], [-6.5, 2], [-2, 2]], '#2563a8'); shape2(c, [[2, -3], [6.5, 2], [2, 2]], '#2563a8'); shape2(c, [[-2, 9], [-5.5, 15], [-2, 15]], '#2563a8'); shape2(c, [[2, 9], [5.5, 15], [2, 15]], '#2563a8'); ell(c, 0, 18, 2.2, 3.4, '#ffb03a'); }),
    bigbomb: sprite(30, 52, c => { rr(c, -9, -20, 18, 38, 8, '#1d1a16'); rr(c, -7.6, -18.6, 15.2, 35.2, 7, '#7d8468'); c.fillStyle = 'rgba(255,255,255,.25)'; c.fillRect(-5, -13, 3, 26); c.fillStyle = '#d9a83a'; c.fillRect(-7.6, -8, 15.2, 3); c.fillStyle = '#1d1a16'; c.fillRect(-.9, -26, 1.8, 8); }),
    // The clearing a big bomb leaves in the jungle: flattened trees and hardly any crater
    landing: sprite(150, 140, c => { ell(c, 0, 0, 70, 64, 'rgba(70,58,30,.55)'); ell(c, 0, 0, 62, 56, '#94804f'); ell(c, 0, 0, 44, 40, '#ab9660'); for (let i = 0; i < 26; i++) { const a = i * .2417 * 6.283 * 1.618, d = 40 + (i * 37 % 20); c.save(); c.translate(Math.cos(a) * d, Math.sin(a) * d * .92); c.rotate(a + 1.57); rr(c, -1.6, -8, 3.2, 16, 1, i % 2 ? '#5d4525' : '#70552f'); c.restore(); } c.strokeStyle = '#fff'; c.lineWidth = 3.4; c.beginPath(); c.moveTo(-9, -12); c.lineTo(-9, 12); c.moveTo(9, -12); c.lineTo(9, 12); c.moveTo(-9, 0); c.lineTo(9, 0); c.stroke(); }),
    chaff: sprite(110, 90, c => { c.filter = 'blur(5px)'; [[-12, 4, 30, 24], [14, -4, 30, 26], [0, 8, 34, 20]].forEach(a => ell(c, ...a, 'rgba(205,222,238,.42)')); c.filter = 'none'; for (let i = 0; i < 60; i++) { const a = i * 2.4, d = Math.sqrt(i / 60) * 40; c.save(); c.translate(Math.cos(a) * d, Math.sin(a) * d * .78); c.rotate(i * 1.7); c.fillStyle = i % 3 ? 'rgba(235,244,252,.9)' : '#fff'; c.fillRect(-2.6, -.6, 5.2, 1.2); c.restore(); } }),
    // The Gulf War and the Balkans
    ac130: sprite(120, 96, c => { c.scale(1.12, 1.12); monoplane(c, { span: 49, chord: 13, len: 33, wide: 8.6, engines: [-30, -15.5, 15.5, 30], wing: '#4f565c', body: '#646c73', nose: '#2b2f33', tail: '#3d4348', marks: US, glass: 6 }); if (layer === 'base') { c.fillStyle = '#1d1a16'; [[5, 1.6], [10, 2.2], [15, 1.6]].forEach(([y, h]) => c.fillRect(-14, y - h / 2, 8, h)); } }),
    f117: sprite(74, 84, c => { if (layer !== 'base') return; shape2(c, [[0, -38], [6, -18], [33, 18], [27, 23], [9, 12], [16, 34], [11, 37], [0, 22], [-11, 37], [-16, 34], [-9, 12], [-27, 23], [-33, 18], [-6, -18]], '#2f343b'); shape2(c, [[0, -34], [7, -10], [6, 16], [0, 21], [-6, 16], [-7, -10]], '#454c55'); c.fillStyle = 'rgba(255,255,255,.14)'; c.beginPath(); c.moveTo(0, -34); c.lineTo(-7, -10); c.lineTo(-6, 16); c.lineTo(0, 0); c.fill(); shape2(c, [[0, -25], [3.4, -13], [0, -9], [-3.4, -13]], '#c9973a'); }),
    f15: sprite(84, 104, c => { c.translate(0, -2); if (layer === 'base') [-1, 1].forEach(q => { rr(c, q * 6.4 - 4.6, -14, 9.2, 56, 3, '#1d1a16'); rr(c, q * 6.4 - 3.4, -13, 6.8, 54, 2, '#76818b'); c.fillStyle = '#23272b'; c.fillRect(q * 6.4 - 3.2, 37, 6.4, 5); }); jet(c, { span: 34, len: 43, sweep: 19, chord: 25, wide: 5.8, wing: '#8b97a1', body: '#a3afb8', nose: '#7b8791', tail: '#5f6a74', marks: US }); if (layer === 'base') [-1, 1].forEach(q => { c.fillStyle = '#1d1a16'; c.fillRect(q * 11 - 1.5, 19, 3, 18); c.fillStyle = '#5f6a74'; c.fillRect(q * 11 - .7, 20, 1.4, 16); }); }),
    f15e: sprite(84, 104, c => { c.translate(0, -2); if (layer === 'base') [-1, 1].forEach(q => { rr(c, q * 7 - 5.4, -16, 10.8, 58, 3, '#1d1a16'); rr(c, q * 7 - 4.2, -15, 8.4, 56, 2, '#4d555d'); c.fillStyle = '#c9772a'; c.fillRect(q * 7 - 3.2, 38, 6.4, 3.6); }); jet(c, { span: 34, len: 43, sweep: 19, chord: 25, wide: 5.8, wing: '#59626b', body: '#6d7780', nose: '#4a525a', tail: '#3f474e', marks: US }); if (layer === 'base') { [-1, 1].forEach(q => { c.fillStyle = '#1d1a16'; c.fillRect(q * 11.5 - 1.5, 19, 3, 18); }); rr(c, -2.6, -12, 5.2, 8, 2.4, '#14202a'); rr(c, -1.7, -11, 3.4, 6, 1.6, '#7fb2c9'); } }),
    tornado: sprite(66, 88, c => { c.translate(0, -2); jet(c, { span: 28, len: 38, sweep: 13, chord: 12, wide: 6.6, wing: '#c79a78', body: '#d9ad8a', nose: '#8a6f5b', tail: '#7b5c48', marks: US }); }),
    mig29: sprite(66, 86, c => { c.translate(0, -2); if (layer === 'base') [-1, 1].forEach(q => { rr(c, q * 6 - 4, -8, 8, 42, 3, '#1d1a16'); rr(c, q * 6 - 2.9, -7, 5.8, 40, 2, '#7f8a63'); }); jet(c, { span: 28, len: 36, sweep: 16, chord: 19, wide: 5, wing: '#8c9468', body: '#a7ab7c', nose: '#4a4f45', tail: '#c4342a', marks: SOVIET }); }),
    a10: sprite(90, 88, c => { if (layer !== 'base') { US[layer].mark(c, -29, 1); US[layer].mark(c, 29, 1); return; } shape2(c, [[-41, -5], [41, -5], [40, 7], [-40, 7]], '#5b6650'); c.fillStyle = 'rgba(255,255,255,.16)'; c.fillRect(-39, -4, 78, 3); shape2(c, [[-17, 28], [17, 28], [17, 36], [-17, 36]], '#55604b'); shape2(c, [[-5.5, -30], [-2.6, -38], [2.6, -38], [5.5, -30], [5.5, 14], [2.4, 37], [-2.4, 37], [-5.5, 14]], '#6d7960'); [-1, 1].forEach(q => { rr(c, q * 9.6 - 4.6, 8, 9.2, 20, 4, '#1d1a16'); rr(c, q * 9.6 - 3.5, 9, 7, 18, 3, '#828d73'); c.fillStyle = '#23272b'; c.fillRect(q * 9.6 - 2.8, 9.4, 5.6, 2.4); c.fillStyle = '#1d1a16'; c.fillRect(q * 17 - 1.5, 25, 3, 14); rr(c, q * 15 - 3, -9, 6, 17, 3, '#4d5744'); }); c.fillStyle = '#1d1a16'; c.fillRect(-1.2, -43, 2.4, 7); rr(c, -3, -28, 6, 13, 3, '#14202a'); rr(c, -2, -27, 4, 11, 2, '#7fb2c9'); }),
    f16: sprite(68, 84, c => { c.translate(0, -2); jet(c, { span: 27, len: 37, sweep: 17, chord: 20, wide: 5.4, wing: '#7d8894', body: '#97a3ae', nose: '#6c7782', tail: '#c4342a', marks: US }); }),
    b2: sprite(152, 66, c => { if (layer !== 'base') return; shape2(c, [[0, -28], [71, 15], [64, 23], [45, 11], [28, 25], [13, 13], [0, 24], [-13, 13], [-28, 25], [-45, 11], [-64, 23], [-71, 15]], '#3b424a'); shape2(c, [[0, -24], [15, -4], [11, 12], [0, 19], [-11, 12], [-15, -4]], '#525b64'); c.strokeStyle = 'rgba(255,255,255,.18)'; c.lineWidth = 2; c.beginPath(); c.moveTo(-68, 15); c.lineTo(0, -26); c.lineTo(68, 15); c.stroke(); [-1, 1].forEach(q => rr(c, q * 21 - 5, -4, 10, 13, 4, '#2a2f35')); shape2(c, [[-6, -17], [0, -20], [6, -17], [4, -13], [-4, -13]], '#c9973a'); }),
    kc135: sprite(150, 150, c => { c.translate(0, -8); if (layer === 'base') [[-44, 15], [-25, 4], [25, 4], [44, 15]].forEach(([x, y]) => { rr(c, x - 4.6, y - 11, 9.2, 18, 4, '#1d1a16'); rr(c, x - 3.4, y - 10, 6.8, 16, 3, '#6f7a83'); }); jet(c, { span: 66, len: 56, sweep: 35, chord: 20, wide: 8, wing: '#8f9aa3', body: '#aab4bc', nose: '#6c7782', tail: '#2563a8', marks: US }); if (layer === 'base') { c.fillStyle = '#1d1a16'; c.fillRect(-2, 53, 4, 28); c.fillStyle = '#ffd257'; c.fillRect(-1.1, 54, 2.2, 26); shape2(c, [[-8, 70], [0, 66], [8, 70], [0, 73]], '#8f9aa3'); } }),
    // Vehicles drive down the screen, like the trucks. m1 is on your side and drives up.
    scud: sprite(40, 84, c => { ell(c, 4, 4, 14, 34, 'rgba(20,15,5,.4)'); rr(c, -12, -34, 24, 68, 3, '#1d1a16'); rr(c, -10.6, -32.6, 21.2, 65, 2, '#8b8154'); [-24, -10, 4, 18].forEach(y => { c.fillStyle = '#1d1a16'; c.fillRect(-14, y, 3, 9); c.fillRect(11, y, 3, 9); }); rr(c, -8, 23, 16, 8, 2, '#8fb0bb'); rr(c, -5, -31, 10, 50, 4, '#1d1a16'); rr(c, -3.8, -30, 7.6, 48, 3, '#dfe3d6'); shape2(c, [[-3.8, 17], [0, 27], [3.8, 17]], '#c4342a'); }),
    decoy: sprite(40, 84, c => { ell(c, 4, 4, 14, 34, 'rgba(20,15,5,.4)'); rr(c, -12, -34, 24, 68, 3, '#1d1a16'); rr(c, -10.6, -32.6, 21.2, 65, 2, '#93896a'); [-24, -10, 4, 18].forEach(y => { c.fillStyle = '#1d1a16'; c.fillRect(-14, y, 3, 9); c.fillRect(11, y, 3, 9); }); rr(c, -8, 23, 16, 8, 2, '#8fb0bb'); rr(c, -9, -31, 18, 50, 8, '#1d1a16'); rr(c, -7.6, -29.6, 15.2, 47, 7, '#a9a184'); c.fillStyle = 'rgba(0,0,0,.25)'; [-20, -8, 4].forEach(y => c.fillRect(-7.6, y, 15.2, 1.6)); }),
    m1: sprite(46, 74, c => { ell(c, 3, 2, 18, 26, 'rgba(40,30,10,.4)'); [-1, 1].forEach(q => { rr(c, q * 13.5 - 4.5, -24, 9, 48, 3, '#1d1a16'); c.fillStyle = '#6f6448'; for (let y = -21; y < 21; y += 5) c.fillRect(q * 13.5 - 3.3, y, 6.6, 2.6); }); rr(c, -11, -23, 22, 45, 3, '#1d1a16'); rr(c, -9.8, -21.8, 19.6, 42.6, 2, '#cdb27c'); c.fillStyle = '#1d1a16'; c.fillRect(-2.2, -35, 4.4, 27); c.fillStyle = '#b89c67'; c.fillRect(-1.1, -34, 2.2, 26); shape2(c, [[-10, -8], [10, -8], [11, 4], [8, 13], [-8, 13], [-11, 4]], '#dcc38e'); ell(c, -4, 0, 3, 3, '#8d7950'); c.fillStyle = '#fff'; c.fillRect(-7, 7, 14, 3); c.fillStyle = '#2563a8'; c.fillRect(-7, 8, 14, 1.4); }),
    t72: sprite(46, 72, c => { ell(c, 3, 2, 18, 25, 'rgba(40,30,10,.4)'); [-1, 1].forEach(q => { rr(c, q * 13 - 4.5, -23, 9, 44, 3, '#1d1a16'); c.fillStyle = '#4f4a38'; for (let y = -20; y < 19; y += 5) c.fillRect(q * 13 - 3.3, y, 6.6, 2.6); }); rr(c, -10, -22, 20, 41, 3, '#1d1a16'); rr(c, -8.8, -20.8, 17.6, 38.6, 2, '#6d6840'); c.fillStyle = '#1d1a16'; c.fillRect(-2.4, 6, 4.8, 28); c.fillStyle = '#857e50'; c.fillRect(-1.3, 6, 2.6, 27); ell(c, 0, 0, 11, 11, '#1d1a16'); ell(c, 0, 0, 9.8, 9.8, '#857e50'); ell(c, -3, -2, 3.4, 3.4, '#4f4a30'); c.fillStyle = '#c4342a'; c.fillRect(-6, -17, 12, 3); }),
    spg: sprite(46, 76, c => { ell(c, 3, 0, 18, 26, 'rgba(40,30,10,.4)'); rr(c, -13, -27, 26, 48, 4, '#1d1a16'); rr(c, -11.6, -25.6, 23.2, 45, 3, '#787047'); rr(c, -9, -22, 18, 26, 3, '#1d1a16'); rr(c, -7.8, -20.8, 15.6, 23.6, 2, '#948b5a'); c.fillStyle = '#1d1a16'; c.fillRect(-3, 1, 6, 35); c.fillStyle = '#948b5a'; c.fillRect(-1.8, 2, 3.6, 31); c.fillStyle = '#c4342a'; c.fillRect(-6, -18, 12, 3); }),
    command: sprite(76, 66, c => { ell(c, 3, 5, 34, 27, 'rgba(20,25,10,.45)'); rr(c, -31, -25, 62, 48, 5, '#1d1a16'); rr(c, -29.4, -23.4, 58.8, 44.8, 4, '#8b8f84'); rr(c, -29.4, -23.4, 58.8, 18, 4, '#a7ab9e'); rr(c, -20, -15, 16, 13, 2, '#5b6057'); ell(c, 15, -8, 9.4, 9.4, '#1d1a16'); ell(c, 15, -8, 8, 8, '#e1e5dc'); ell(c, 15, -8, 2, 2, '#c4342a'); c.fillStyle = '#c4342a'; c.fillRect(-24, 11, 48, 4); }),
    // 2001 to the present
    f22: sprite(84, 98, c => { c.translate(0, -2); if (layer === 'base') [-1, 1].forEach(q => { rr(c, q * 6 - 5, -10, 10, 50, 2, '#1d1a16'); rr(c, q * 6 - 3.8, -9, 7.6, 47, 1.5, '#77828c'); c.fillStyle = '#23272b'; c.fillRect(q * 6 - 3, 35, 6, 4); }); jet(c, { span: 34, len: 41, sweep: 25, chord: 27, wide: 5.6, wing: '#7f8b96', body: '#98a4ae', nose: '#717d88', tail: '#5b6670', marks: US }); if (layer === 'base') [-1, 1].forEach(q => shape2(c, [[q * 11, 18], [q * 16, 26], [q * 15, 37], [q * 11, 33]], '#5b6670')); }),
    f35: sprite(76, 90, c => { c.translate(0, -2); if (layer === 'base') { rr(c, -6.5, -10, 13, 50, 4, '#1d1a16'); rr(c, -5.2, -9, 10.4, 47, 3, '#66717b'); ell(c, 0, 39, 4.6, 3, '#23272b'); } jet(c, { span: 30, len: 37, sweep: 18, chord: 24, wide: 6.4, wing: '#6a7681', body: '#828e98', nose: '#5b6771', tail: '#4b555e', marks: US }); if (layer === 'base') [-1, 1].forEach(q => shape2(c, [[q * 9, 17], [q * 14, 25], [q * 13, 36], [q * 9, 31]], '#4b555e')); }),
    drone: sprite(40, 46, c => { if (layer !== 'base') return; shape2(c, [[0, -4], [17, 11], [16, 15], [0, 10], [-16, 15], [-17, 11]], '#8b97a1'); shape2(c, [[-2.6, -14], [0, -20], [2.6, -14], [2.6, 14], [-2.6, 14]], '#c3ccd3'); shape2(c, [[0, 11], [7, 18], [0, 16], [-7, 18]], '#5b6771'); c.fillStyle = '#2563a8'; c.fillRect(-2.6, 3, 5.2, 3); ell(c, 0, -11, 1.4, 2.4, '#14202a'); }),
    cv22: sprite(116, 84, c => { monoplane(c, { span: 40, chord: 12, len: 30, wide: 8, engines: [-37, 37], wing: '#5d676f', body: '#74808a', nose: '#3a4147', tail: '#4a535a', marks: US, glass: 6 }); }),
    technical: sprite(34, 62, c => { ell(c, 3, 3, 12, 25, 'rgba(20,15,5,.4)'); [-17, 12].forEach(y => { c.fillStyle = '#1d1a16'; c.fillRect(-12, y, 4, 9); c.fillRect(8, y, 4, 9); }); rr(c, -10, -25, 20, 50, 4, '#1d1a16'); rr(c, -8.8, -23.8, 17.6, 47.6, 3, '#d8d2bd'); rr(c, -7, -21.5, 14, 23, 1.5, '#6f6a58'); rr(c, -7, 4, 14, 6, 2, '#14202a'); c.fillStyle = '#c4342a'; c.fillRect(-7, 19, 14, 2.4); ell(c, 0, -10, 5.2, 5.2, '#1d1a16'); ell(c, 0, -10, 3.8, 3.8, '#7d8468'); c.fillStyle = '#1d1a16'; c.fillRect(-2.6, -10, 1.8, 19); c.fillRect(.8, -10, 1.8, 19); }),
    post: sprite(74, 66, c => { ell(c, 2, 3, 32, 27, 'rgba(40,28,10,.4)'); rr(c, -29, -24, 58, 47, 4, '#1d1a16'); rr(c, -27.6, -22.6, 55.2, 44.2, 3, '#a58a5f'); rr(c, -22, -17, 44, 33, 2, '#7d6643'); rr(c, -19, -15, 18, 14, 1.5, '#1d1a16'); rr(c, -17.8, -13.8, 15.6, 11.6, 1, '#c2a676'); c.strokeStyle = '#3a2e1c'; c.lineWidth = 5; c.beginPath(); c.moveTo(4, -11); c.lineTo(14, -4); c.lineTo(5, 3); c.lineTo(15, 11); c.stroke(); c.fillStyle = '#c4342a'; c.fillRect(-17, 5, 12, 4); }),
    rider: sprite(18, 32, c => { ell(c, 2, 2, 5, 12, 'rgba(20,15,5,.35)'); rr(c, -3.4, -8, 6.8, 18, 3.2, '#1d1a16'); rr(c, -2.4, -7, 4.8, 16, 2.4, '#7a4f2c'); rr(c, -2, -14, 4, 8, 2, '#1d1a16'); rr(c, -1.2, -13.2, 2.4, 7, 1.2, '#8d5f38'); c.fillStyle = '#3d2714'; c.fillRect(-.7, 9, 1.4, 5); ell(c, 0, 0, 5, 3.4, '#1d1a16'); ell(c, 0, 0, 4, 2.5, '#66714a'); ell(c, 0, 0, 2.1, 2.1, '#d8c49a'); }),
    // The future: your invented fighter, and machines that nobody can trace
    falcata: sprite(92, 84, c => { if (layer !== 'base') return; shape2(c, [[0, -8], [40, -21], [43, -14], [30, 15], [12, 22], [-12, 22], [-30, 15], [-43, -14], [-40, -21]], '#5f7f98'); [-1, 1].forEach(q => { ell(c, q * 24, 0, 9.6, 9.6, '#14202a'); ell(c, q * 24, 0, 7.8, 7.8, '#33495a'); c.strokeStyle = '#8fb4c9'; c.lineWidth = 1.6; for (let k = 0; k < 3; k++) { const a = k * 1.047; c.beginPath(); c.moveTo(q * 24 - Math.cos(a) * 7, -Math.sin(a) * 7); c.lineTo(q * 24 + Math.cos(a) * 7, Math.sin(a) * 7); c.stroke(); } shape2(c, [[q * 5, 20], [q * 13, 31], [q * 9, 35], [q * 3, 28]], '#4a6579'); }); shape2(c, [[0, -38], [6, -20], [8.4, 6], [5.6, 30], [-5.6, 30], [-8.4, 6], [-6, -20]], '#c9d8e2'); c.fillStyle = '#2563a8'; c.fillRect(-7.6, 10, 15.2, 3.6); rr(c, -3.4, -21, 6.8, 15, 3.4, '#14202a'); rr(c, -2.3, -19.8, 4.6, 12.4, 2.3, '#7fd4ff'); }),
    wasp: sprite(50, 50, c => { shape2(c, [[0, -9], [19, -17], [15, 4], [6, 9], [0, 19], [-6, 9], [-15, 4], [-19, -17]], '#3a3550'); shape2(c, [[0, -17], [6, -3], [0, 12], [-6, -3]], '#5b5478'); ell(c, 0, -3, 3.8, 3.8, '#1d1a16'); ell(c, 0, -3, 2.6, 2.6, '#ff8a3a'); }),
    lancer: sprite(50, 78, c => { shape2(c, [[0, -35], [7, -8], [19, 14], [15, 24], [6, 17], [4, 31], [-4, 31], [-6, 17], [-15, 24], [-19, 14], [-7, -8]], '#3a3550'); shape2(c, [[0, -29], [4, -4], [3, 18], [-3, 18], [-4, -4]], '#6a618a'); c.fillStyle = '#ff8a3a'; c.fillRect(-1.2, -14, 2.4, 22); }),
    meridian: sprite(84, 96, c => { shape2(c, [[0, -4], [20, 6], [38, 24], [36, 32], [12, 28], [-12, 28], [-36, 32], [-38, 24], [-20, 6]], '#2f4d78'); [-1, 1].forEach(q => { shape2(c, [[q * 22, 10], [q * 34, 23], [q * 33, 28], [q * 18, 24]], '#5f86b8'); rr(c, q * 14 - 4.5, 26, 9, 12, 2, '#1d1a16'); rr(c, q * 14 - 3, 27, 6, 10, 1, '#8a949c'); }); shape2(c, [[0, -45], [7.6, -22], [11, 20], [7, 36], [-7, 36], [-11, 20], [-7.6, -22]], '#f1f4f6'); c.fillStyle = '#2563a8'; c.fillRect(-10, 12, 20, 4); c.fillRect(-10.4, 18, 20.8, 2); rr(c, -4, -25, 8, 19, 4, '#14202a'); rr(c, -2.7, -23.6, 5.4, 16, 2.7, '#7fd4ff'); }),
    shade: sprite(64, 60, c => { shape2(c, [[0, 24], [-9, 8], [-28, 14], [-24, -4], [-10, -14], [0, -10], [10, -14], [24, -4], [28, 14], [9, 8]], '#1f6b62'); shape2(c, [[0, 14], [-7, 2], [-5, -8], [5, -8], [7, 2]], '#3fa896'); ell(c, 0, -2, 4.6, 5.6, '#0e2a27'); ell(c, 0, -2, 3, 4, '#d2ff6b'); [-1, 1].forEach(q => ell(c, q * 19, 5, 2.4, 2.4, '#d2ff6b')); }),
    mite: sprite(48, 48, c => { shape2(c, [[0, 18], [-6, 6], [-19, 9], [-15, -6], [-5, -8], [0, -17], [5, -8], [15, -6], [19, 9], [6, 6]], '#2a8274'); ell(c, 0, -1, 4.4, 5.6, '#0e2a27'); ell(c, 0, -1, 2.8, 4, '#d2ff6b'); }),
    barb: sprite(50, 78, c => { shape2(c, [[0, -36], [6, -8], [20, 20], [9, 16], [5, 32], [0, 24], [-5, 32], [-9, 16], [-20, 20], [-6, -8]], '#1f6b62'); shape2(c, [[0, -30], [3, -4], [2.4, 16], [-2.4, 16], [-3, -4]], '#d2ff6b'); }),
    pod: sprite(56, 50, c => { rr(c, -25, -13, 50, 26, 6, '#1d1a16'); rr(c, -23.4, -11.4, 46.8, 22.8, 5, '#e8ecef'); c.fillStyle = '#e8762c'; c.fillRect(-23.4, -3, 46.8, 6); [-14, 0, 14].forEach(x => { ell(c, x, 0, 4.4, 4.4, '#1d1a16'); ell(c, x, 0, 3, 3, '#7fd4ff'); }); c.strokeStyle = '#1d1a16'; c.lineWidth = 2.4; [-1, 1].forEach(q => { c.beginPath(); c.moveTo(q * 10, -12); c.lineTo(q * 16, -21); c.lineTo(q * 9, -23); c.stroke(); }); }),
    moonbase: sprite(150, 100, c => { [[-44, 14, 22], [44, 14, 22], [0, 2, 33]].forEach(([x, y, r]) => { ell(c, x + 5, y + 7, r, r * .9, 'rgba(0,0,0,.3)'); ell(c, x, y, r, r, '#1d1a16'); ell(c, x, y, r - 1.8, r - 1.8, '#dfe5ea'); ell(c, x - r * .2, y - r * .25, r * .55, r * .5, '#fff'); c.fillStyle = '#2563a8'; c.fillRect(x - r * .5, y + r * .38, r, 4); }); rr(c, -34, 10, 68, 9, 3, '#8a949c'); [-60, 60].forEach(x => { rr(c, x - 8, -26, 16, 20, 2, '#1d3f63'); c.fillStyle = '#4f86b5'; c.fillRect(x - 6, -24, 12, 7); c.fillRect(x - 6, -15, 12, 7); }); }),
    blocker: sprite(100, 100, c => { for (let k = 0; k < 5; k++) { c.save(); c.rotate(k * 1.2566); shape2(c, [[-9, -18], [-12, -36], [0, -47], [12, -36], [9, -18]], '#174f49'); shape2(c, [[-3, -20], [0, -40], [3, -20]], '#2a8274'); c.restore(); } ell(c, 0, 0, 25, 25, '#1d1a16'); ell(c, 0, 0, 23, 23, '#1f6b62'); ell(c, 0, 0, 14, 14, '#0e2a27'); ell(c, 0, 0, 10, 10, '#d2ff6b'); ell(c, -3, -3, 3.6, 3.6, '#f7ffe0'); }),
    hauler: sprite(60, 104, c => { [-34, -10, 14].forEach(y => { rr(c, -23, y, 46, 21, 3, '#1d1a16'); rr(c, -21.4, y + 1.6, 42.8, 17.8, 2, '#e0a92e'); c.fillStyle = 'rgba(0,0,0,.18)'; for (let x = -16; x < 20; x += 8) c.fillRect(x, y + 2, 2, 17); }); shape2(c, [[0, -50], [9, -36], [9, 38], [-9, 38], [-9, -36]], '#e8ecef'); rr(c, -4, -41, 8, 8, 3, '#14202a'); rr(c, -3, -40, 6, 5, 2, '#7fd4ff'); [-14, 0, 14].forEach(x => { rr(c, x - 5, 36, 10, 12, 2, '#1d1a16'); rr(c, x - 3.4, 37, 6.8, 10, 1, '#8a949c'); }); }),
    mothership: sprite(380, 380, c => { const arm = (k, n, pts, col) => { c.save(); c.rotate(k / n * 6.2832); shape2(c, pts, col); c.restore(); };
      for (let k = 0; k < 8; k++) arm(k + .5, 8, [[-30, -120], [-20, -168], [0, -187], [20, -168], [30, -120]], '#123f3a'); ell(c, 0, 0, 160, 160, '#1d1a16'); ell(c, 0, 0, 157, 157, '#1a5a53');
      for (let k = 0; k < 16; k++) arm(k, 16, [[-11, -96], [-20, -148], [0, -155], [20, -148], [11, -96]], k % 2 ? '#1f6b62' : '#257a6f'); for (let k = 0; k < 16; k++) { const a = (k + .5) / 16 * 6.2832; ell(c, Math.cos(a) * 124, Math.sin(a) * 124, 5, 5, '#0e2a27'); ell(c, Math.cos(a) * 124, Math.sin(a) * 124, 3.2, 3.2, '#d2ff6b'); }
      ell(c, 0, 0, 94, 94, '#1d1a16'); ell(c, 0, 0, 91, 91, '#174f49'); for (let k = 0; k < 8; k++) arm(k, 8, [[-13, -28], [-27, -80], [0, -88], [27, -80], [13, -28]], '#2a8274'); ell(c, 0, 0, 32, 32, '#1d1a16'); ell(c, 0, 0, 29, 29, '#0e2a27'); ell(c, 0, 0, 14, 14, '#d2ff6b'); }),
    node: sprite(72, 72, c => { for (let k = 0; k < 6; k++) { c.save(); c.rotate(k * 1.047); shape2(c, [[-7, -20], [0, -34], [7, -20]], '#174f49'); c.restore(); } ell(c, 0, 0, 25, 25, '#1d1a16'); ell(c, 0, 0, 23, 23, '#2a8274'); ell(c, 0, 0, 14, 14, '#0e2a27'); ell(c, 0, 0, 10, 10, '#ff5ea8'); ell(c, -3, -3, 3.4, 3.4, '#ffd9ea'); }),
    mind: sprite(120, 120, c => { ell(c, 0, 0, 56, 56, '#1d1a16'); ell(c, 0, 0, 53, 53, '#123f3a'); for (let k = 0; k < 9; k++) { c.save(); c.rotate(k * .698); shape2(c, [[-7, -36], [0, -52], [7, -36]], '#2a8274'); c.restore(); } ell(c, 0, 0, 35, 35, '#1d1a16'); ell(c, 0, 0, 32, 32, '#a12d6b'); ell(c, 0, 0, 24, 24, '#ff5ea8'); ell(c, -7, -8, 9, 9, '#ffd9ea'); }),
    lander: sprite(96, 96, c => { for (let k = 0; k < 3; k++) { c.save(); c.rotate(k * 2.0944); shape2(c, [[-7, -20], [-10, -40], [0, -46], [10, -40], [7, -20]], '#123f3a'); c.restore(); } shape2(c, [[0, -30], [26, -15], [26, 15], [0, 30], [-26, 15], [-26, -15]], '#1f6b62'); shape2(c, [[0, -20], [17, -10], [17, 10], [0, 20], [-17, 10], [-17, -10]], '#2a8274'); ell(c, 0, 0, 11, 11, '#0e2a27'); ell(c, 0, 0, 8, 8, '#d2ff6b'); ell(c, -2, -2, 3, 3, '#f7ffe0'); }),
    frigate: sprite(92, 184, c => { [-1, 1].forEach(q => { shape2(c, [[q * 14, 10], [q * 42, 44], [q * 42, 66], [q * 14, 60]], '#5f7f98'); rr(c, q * 30 - 7, 58, 14, 26, 3, '#1d1a16'); rr(c, q * 30 - 5, 60, 10, 22, 2, '#8a949c'); }); shape2(c, [[0, -88], [13, -58], [18, 30], [14, 78], [-14, 78], [-18, 30], [-13, -58]], '#dfe5ea'); c.fillStyle = '#2563a8'; c.fillRect(-17, 18, 34, 7); rr(c, -7, -46, 14, 22, 4, '#14202a'); rr(c, -5, -44, 10, 8, 2, '#7fd4ff'); [[0, -8], [0, 46]].forEach(([x, y]) => { rr(c, x - 9, y - 9, 18, 18, 4, '#1d1a16'); rr(c, x - 7, y - 7, 14, 14, 3, '#8b97a1'); rr(c, x - 2, y - 20, 4, 16, 1, '#1d1a16'); }); }),
    dart: sprite(76, 92, c => { shape2(c, [[0, 2], [30, 26], [33, 36], [12, 30], [-12, 30], [-33, 36], [-30, 26]], '#c62b2b'); shape2(c, [[0, -43], [6, -20], [10, 24], [6, 36], [-6, 36], [-10, 24], [-6, -20]], '#f1f4f6'); c.fillStyle = '#c62b2b'; c.fillRect(-9, 14, 18, 4); rr(c, -3.4, -23, 6.8, 17, 3.4, '#14202a'); rr(c, -2.2, -21.6, 4.4, 14, 2.2, '#7fd4ff'); [-5, 5].forEach(x => { rr(c, x - 3.4, 33, 6.8, 9, 2, '#1d1a16'); rr(c, x - 2, 34, 4, 7, 1, '#8a949c'); }); }),
    bulwark: sprite(92, 84, c => { shape2(c, [[-14, -22], [14, -22], [40, -6], [43, 20], [26, 32], [-26, 32], [-43, 20], [-40, -6]], '#3f6d93'); [-1, 1].forEach(q => { shape2(c, [[q * 20, -14], [q * 37, -3], [q * 39, 16], [q * 24, 24]], '#5f8fb5'); rr(c, q * 26 - 6, 26, 12, 11, 2, '#1d1a16'); rr(c, q * 26 - 4, 27, 8, 9, 1, '#8a949c'); }); shape2(c, [[0, -37], [12, -22], [13, 24], [8, 33], [-8, 33], [-13, 24], [-12, -22]], '#e3e9ed'); rr(c, -4.6, -25, 9.2, 13, 4, '#14202a'); rr(c, -3.2, -23.6, 6.4, 10, 3, '#7fd4ff'); c.strokeStyle = '#3f6d93'; c.lineWidth = 3; c.beginPath(); c.arc(0, 6, 7, 0, 7); c.stroke(); }),
    shepherd: sprite(96, 84, c => { shape2(c, [[0, -8], [44, 6], [45, 16], [16, 18], [12, 30], [-12, 30], [-16, 18], [-45, 16], [-44, 6]], '#e0a92e'); [-1, 1].forEach(q => { ell(c, q * 31, 9, 8.6, 8.6, '#1d1a16'); ell(c, q * 31, 9, 6.6, 6.6, '#f6e2a8'); ell(c, q * 31, 9, 2.6, 2.6, '#c62b2b'); }); shape2(c, [[0, -38], [8, -20], [9.6, 20], [6, 35], [-6, 35], [-9.6, 20], [-8, -20]], '#f1f4f6'); rr(c, -3.8, -23, 7.6, 14, 3.8, '#14202a'); rr(c, -2.6, -21.6, 5.2, 11, 2.6, '#7fd4ff'); rr(c, -4, 31, 8, 9, 2, '#1d1a16'); rr(c, -2.4, 32, 4.8, 7, 1, '#8a949c'); }),
    mate: sprite(36, 36, c => { shape2(c, [[0, -14], [5, -2], [14, 8], [5, 7], [0, 12], [-5, 7], [-14, 8], [-5, -2]], '#e0a92e'); ell(c, 0, -1, 3, 3, '#14202a'); ell(c, 0, -1, 1.9, 1.9, '#7fd4ff'); }),
    target: sprite(50, 50, c => { [[-16, -16], [16, -16], [16, 16], [-16, 16]].forEach(([x, y]) => { c.strokeStyle = '#1d1a16'; c.lineWidth = 6; c.beginPath(); c.moveTo(0, 0); c.lineTo(x, y); c.stroke(); ell(c, x, y, 6.4, 6.4, '#1d1a16'); ell(c, x, y, 4.8, 4.8, '#cfd4d9'); }); [[15, '#1d1a16'], [13.4, '#fff'], [10, '#e8762c'], [6.6, '#fff'], [3.4, '#e8762c']].forEach(([r, col]) => ell(c, 0, 0, r, r, col)); }),
    rock: sprite(72, 72, c => { const r = rng(5), ring = (k, col) => shape2(c, Array.from({ length: 11 }, (_, i) => { const a = i / 11 * 6.283; return [Math.cos(a) * (28 + 5 * Math.sin(i * 2.7)) * k, Math.sin(a) * (28 + 5 * Math.sin(i * 2.7)) * k]; }), col); ring(1, '#6f6a72'); c.save(); c.translate(-4, -5); c.lineWidth = 0; shape2(c, Array.from({ length: 11 }, (_, i) => { const a = i / 11 * 6.283, d = (21 + 4 * Math.sin(i * 2.7)); return [Math.cos(a) * d, Math.sin(a) * d]; }), '#918b93'); c.restore(); [[-9, -8, 6], [8, 4, 7.5], [-6, 13, 4.6], [10, -13, 4]].forEach(([x, y, d]) => { ell(c, x, y, d, d * .85, '#5d5860'); ell(c, x + 1, y + 1.4, d * .78, d * .62, '#78727b'); }); }),
    fort: sprite(112, 112, c => { shape2(c, [[-24, -52], [24, -52], [52, -24], [52, 24], [24, 52], [-24, 52], [-52, 24], [-52, -24]], '#2a263c'); shape2(c, [[-19, -42], [19, -42], [42, -19], [42, 19], [19, 42], [-19, 42], [-42, 19], [-42, -19]], '#474062'); [0, 1, 2, 3].forEach(k => { c.save(); c.rotate(k * 1.5708 + .785); rr(c, -9, -49, 18, 13, 3, '#1d1a16'); rr(c, -7, -47, 14, 9, 2, '#6a618a'); c.restore(); }); ell(c, 0, 0, 25, 25, '#1d1a16'); ell(c, 0, 0, 22.5, 22.5, '#5b5478'); }),
    fortGun: sprite(40, 92, c => { [-7, 0, 7].forEach(x => { rr(c, x - 2.8, -42, 5.6, 34, 2, '#1d1a16'); rr(c, x - 1.6, -41, 3.2, 32, 1.4, '#8d86a8'); }); ell(c, 0, 0, 14, 14, '#1d1a16'); ell(c, 0, 0, 12, 12, '#7a7299'); ell(c, 0, 0, 5.4, 5.4, '#ff8a3a'); ell(c, -1.4, -1.4, 2, 2, '#ffe0a8'); }),
    turret: sprite(68, 68, c => { shape2(c, [[0, -31], [27, -15], [27, 15], [0, 31], [-27, 15], [-27, -15]], '#2a263c'); shape2(c, [[0, -24], [21, -12], [21, 12], [0, 24], [-21, 12], [-21, -12]], '#4d4668'); }),
    core: sprite(128, 128, c => { shape2(c, [[-60, -22], [-22, -60], [22, -60], [60, -22], [60, 22], [22, 60], [-22, 60], [-60, 22]], '#2a263c'); shape2(c, [[-48, -18], [-18, -48], [18, -48], [48, -18], [48, 18], [18, 48], [-18, 48], [-48, 18]], '#474062'); for (let k = 0; k < 8; k++) { const a = k * .7854 + .39; ell(c, Math.cos(a) * 41, Math.sin(a) * 41, 5.6, 5.6, '#1d1a16'); ell(c, Math.cos(a) * 41, Math.sin(a) * 41, 3.8, 3.8, '#ff8a3a'); } ell(c, 0, 0, 27, 27, '#1d1a16'); ell(c, 0, 0, 24, 24, '#c9531f'); ell(c, 0, 0, 17, 17, '#ff8a3a'); ell(c, -4, -5, 7, 7, '#ffe0a8'); }),
    station: sprite(150, 130, c => { rr(c, -72, -61, 144, 122, 12, '#1d1a16'); rr(c, -70, -59, 140, 118, 10, '#b9bec4'); rr(c, -64, -53, 128, 106, 7, '#cfd4d9'); c.strokeStyle = '#2563a8'; c.lineWidth = 3; c.strokeRect(-58, -47, 116, 94); rr(c, 18, 6, 36, 34, 3, '#1d1a16'); rr(c, 20, 8, 32, 30, 2, '#eef1f4'); c.fillStyle = '#2563a8'; c.fillRect(20, 20, 32, 5); [[-40, 24], [-14, 27]].forEach(([x, y]) => { ell(c, x, y, 12.5, 12.5, '#1d1a16'); ell(c, x, y, 11, 11, '#f4f6f8'); ell(c, x - 3, y - 3, 5, 5, '#fff'); }); ell(c, -6, -17, 27, 27, 'rgba(0,0,0,.25)'); ell(c, -10, -20, 27, 27, '#1d1a16'); ell(c, -10, -20, 25, 25, '#e8ecef'); ell(c, -10, -20, 17, 17, '#d3d9de'); ell(c, -10, -20, 8, 8, '#bcc4cb'); c.strokeStyle = '#1d1a16'; c.lineWidth = 2; [0, 2.09, 4.19].forEach(a => { c.beginPath(); c.moveTo(-10 + Math.cos(a) * 22, -20 + Math.sin(a) * 22); c.lineTo(-10, -20); c.stroke(); }); ell(c, -10, -20, 4, 4, '#c62b2b'); [[30, -30], [44, -30], [30, -16], [44, -16]].forEach(([x, y]) => { rr(c, x - 5.5, y - 5.5, 11, 11, 1.5, '#1d3f63'); c.fillStyle = '#4f86b5'; c.fillRect(x - 4, y - 4, 8, 3); }); }),
    engine: sprite(72, 76, c => { rr(c, -27, -12, 54, 44, 8, '#1d1a16'); rr(c, -25, -10, 50, 40, 6, '#3a3550'); ell(c, 0, -4, 30, 30, '#1d1a16'); ell(c, 0, -4, 27.5, 27.5, '#5b5478'); ell(c, 0, -4, 20, 20, '#1d1a16'); c.strokeStyle = '#ff8a3a'; c.lineWidth = 3; for (let k = 0; k < 6; k++) { const a = k * 1.047; c.beginPath(); c.moveTo(Math.cos(a) * 7, -4 + Math.sin(a) * 7); c.lineTo(Math.cos(a + .5) * 17.5, -4 + Math.sin(a + .5) * 17.5); c.stroke(); } ell(c, 0, -4, 7, 7, '#ffe0a8'); }),
    heart: sprite(116, 116, c => { ell(c, 0, 0, 55, 55, '#1d1a16'); ell(c, 0, 0, 52, 52, '#3a3550'); for (let k = 0; k < 10; k++) { const a = k * .6283; c.save(); c.rotate(a); rr(c, -5, -50, 10, 15, 3, '#7a7299'); c.restore(); } ell(c, 0, 0, 34, 34, '#1d1a16'); ell(c, 0, 0, 31, 31, '#1f7f74'); ell(c, 0, 0, 23, 23, '#3fd0b8'); ell(c, -6, -7, 9, 9, '#d8fff6'); }),
    giant: sprite(372, 372, c => { const ring = (n, r0, r1, col, o) => shape2(c, Array.from({ length: n * 2 }, (_, k) => { const a = (k + o) / (n * 2) * 6.2832, r = k % 2 ? r0 : r1; return [Math.sin(a) * r, -Math.cos(a) * r]; }), col);
      ring(18, 176, 182, '#221e33', 0); ring(6, 168, 172, '#322d46', 0); ell(c, 0, 0, 140, 140, '#1d1a16'); ell(c, 0, 0, 137, 137, '#474062');
      for (let k = 0; k < 6; k++) { c.save(); c.rotate(k * 1.0472 + .5236); shape2(c, [[-26, -168], [26, -168], [17, -92], [-17, -92]], '#3a3550'); rr(c, -13, -158, 26, 8, 3, '#ff8a3a'); rr(c, -9, -140, 18, 5, 2, '#6a618a'); rr(c, -9, -128, 18, 5, 2, '#6a618a'); c.restore(); c.save(); c.rotate(k * 1.0472); rr(c, -30, -134, 60, 46, 6, '#322d46'); for (let q = -2; q < 3; q++) rr(c, q * 10 - 3, -126, 6, 28, 2, '#5b5478'); c.restore(); }
      ell(c, 0, 0, 84, 84, '#1d1a16'); ell(c, 0, 0, 81, 81, '#322d46'); for (let k = 0; k < 24; k++) { const a = k * .2618; ell(c, Math.cos(a) * 73, Math.sin(a) * 73, 2.6, 2.6, k % 4 ? '#6a618a' : '#ff8a3a'); }
      for (let k = 0; k < 6; k++) { c.save(); c.rotate(k * 1.0472); shape2(c, [[-28, -58], [28, -58], [5, -8], [-5, -8]], k % 2 ? '#5b5478' : '#6a618a'); c.restore(); } ell(c, 0, 0, 15, 15, '#1d1a16'); ell(c, 0, 0, 12, 12, '#3fd0b8'); }),
    hive: sprite(116, 104, c => { shape2(c, [[-22, -44], [22, -44], [50, -14], [46, 22], [18, 45], [-18, 45], [-46, 22], [-50, -14]], '#322d46'); shape2(c, [[-17, -35], [17, -35], [38, -11], [35, 17], [14, 35], [-14, 35], [-35, 17], [-38, -11]], '#4d4668'); for (let i = 0; i < 6; i++) { const a = i * 1.047 + .52, x = Math.cos(a) * 25, y = Math.sin(a) * 23; ell(c, x, y, 7.6, 7.6, '#1d1a16'); ell(c, x, y, 5.6, 5.6, i % 2 ? '#ff8a3a' : '#6a618a'); } ell(c, 0, 0, 11, 11, '#1d1a16'); ell(c, 0, 0, 8.6, 8.6, '#ff8a3a'); ell(c, -2, -2, 3.2, 3.2, '#ffe0a8'); }),
    // Homes that must not be hit
    homes: sprite(80, 70, c => { [[-20, -13, -.1, '#b8553a'], [16, -15, .12, '#c46a45'], [-15, 16, .08, '#a94c36'], [20, 14, -.08, '#bd5f3f']].forEach(([x, y, a, col]) => { c.save(); c.translate(x, y); c.rotate(a); c.fillStyle = 'rgba(20,20,10,.35)'; c.fillRect(-11, -5, 28, 19); rr(c, -14, -10, 28, 19, 1.5, '#1d1a16'); c.fillStyle = col; c.fillRect(-12.8, -8.8, 25.6, 16.6); c.fillStyle = 'rgba(255,255,255,.22)'; c.fillRect(-12.8, -8.8, 25.6, 8); c.fillStyle = '#5d3325'; c.fillRect(-12.8, -1, 25.6, 1.4); rr(c, 5, -6, 4, 4, .5, '#e8e0d0'); c.restore(); }); }),
    airfield: sprite(230, 520, c => { rr(c, -100, -250, 200, 500, 14, '#6f8a48'); rr(c, -30, -240, 60, 480, 3, '#2f3437'); rr(c, -28, -238, 56, 476, 2, '#7d8488'); c.fillStyle = '#fff'; for (let y = -200; y < 200; y += 34) c.fillRect(-1.3, y, 2.6, 18); [-222, 206].forEach(y => { for (let x = -22; x < 24; x += 7) c.fillRect(x, y, 3.4, 16); }); c.fillStyle = '#7d8488'; c.fillRect(28, -120, 40, 18); c.fillRect(28, 80, 40, 18); rr(c, 52, -130, 36, 236, 3, '#8a9194'); [[70, -96], [70, -46], [70, 4], [70, 54]].forEach(([x, y]) => { rr(c, x - 12, y - 15, 26, 34, 2, 'rgba(20,20,10,.35)'); rr(c, x - 14, y - 18, 26, 34, 2, '#1d1a16'); rr(c, x - 12.6, y - 16.6, 23.2, 31.2, 1.5, '#a9a594'); c.fillStyle = 'rgba(0,0,0,.18)'; c.fillRect(x - 1.6, y - 16.6, 1.4, 31.2); }); [[-72, -150], [-72, -20], [-66, 130]].forEach(([x, y]) => { rr(c, x - 14, y - 9, 30, 20, 1, 'rgba(20,20,10,.35)'); rr(c, x - 16, y - 12, 30, 20, 1.5, '#1d1a16'); rr(c, x - 14.8, y - 10.8, 27.6, 17.6, 1, '#b8a383'); }); }),
    // Tanks drive down the screen, toward the troops they are attacking
    tank: sprite(48, 72, c => { ell(c, 3, 2, 18, 25, 'rgba(20,25,10,.4)'); [-1, 1].forEach(q => { rr(c, q * 13 - 4.5, -23, 9, 44, 3, '#1d1a16'); c.fillStyle = '#4b4a3d'; for (let y = -20; y < 19; y += 5) c.fillRect(q * 13 - 3.3, y, 6.6, 2.6); }); rr(c, -10, -22, 20, 41, 3, '#1d1a16'); rr(c, -8.8, -20.8, 17.6, 38.6, 2, '#5d6a41'); rr(c, -8.8, -20.8, 17.6, 9, 2, '#4a5534'); c.fillStyle = '#1d1a16'; c.fillRect(-2.4, 6, 4.8, 27); c.fillStyle = '#77845a'; c.fillRect(-1.3, 6, 2.6, 26); ell(c, 0, 0, 10, 11, '#1d1a16'); ell(c, 0, 0, 8.8, 9.8, '#6f7d4f'); ell(c, -2, -3, 4.6, 4.2, '#8b9a68'); ell(c, 3, -3, 2.4, 2.4, '#3c4429'); }),
    runway: sprite(110, 330, c => { rr(c, -38, -162, 76, 324, 4, '#6d7350'); rr(c, -30, -158, 60, 316, 3, '#2f3437'); rr(c, -28, -156, 56, 312, 2, '#7d8488'); c.fillStyle = 'rgba(40,45,50,.35)'; c.fillRect(-13, -150, 6, 300); c.fillRect(7, -150, 6, 300); c.fillStyle = '#fff'; for (let y = -120; y < 120; y += 34) c.fillRect(-1.3, y, 2.6, 18); [-1, 1].forEach(q => { c.fillStyle = '#fff'; for (let x = 6; x < 26; x += 6) c.fillRect(q * x - 1.6, 132, 3.2, 18), c.fillRect(q * x - 1.6, -150, 3.2, 18); for (let y = -152; y <= 152; y += 38) { ell(c, q * 33, y, 3.4, 3.4, 'rgba(255,220,130,.45)'); ell(c, q * 33, y, 1.9, 1.9, '#fff3c4'); } }); }),
    dropzone: sprite(110, 96, c => { ell(c, 0, 2, 50, 41, 'rgba(120,138,150,.45)'); ell(c, 0, 0, 46, 37, '#f7fafb'); [[-30, -14, .5], [30, -14, -.5], [-30, 16, -.5], [30, 16, .5]].forEach(([x, y, a]) => { c.save(); c.translate(x, y); c.rotate(a); rr(c, -10, -4, 20, 8, 1, '#1d1a16'); rr(c, -9, -3, 18, 6, 1, '#f07a24'); c.restore(); }); }),
    section: sprite(56, 40, c => { c.fillStyle = 'rgba(30,40,50,.3)'; c.fillRect(-19, -8, 44, 24); [-7, 7].forEach(y => { rr(c, -22, y - 5, 44, 10, 1.5, '#1d1a16'); rr(c, -21, y - 4, 42, 8, 1, '#7f8b72'); c.fillStyle = 'rgba(20,25,20,.4)'; for (let x = -18; x < 20; x += 6) c.fillRect(x, y - 4, 1.6, 8); }); c.fillStyle = '#4c5546'; [-14, 0, 14].forEach(x => c.fillRect(x - 1.5, -3, 3, 6)); }),
    child: sprite(12, 14, c => { ell(c, 0, 2, 3.7, 3.4, '#1d1a16'); ell(c, 0, 2, 2.9, 2.7, '#fff'); c.fillStyle = '#1d1a16'; c.fillRect(-5, -2.4, 1.8, 5); c.fillRect(3.2, -2.4, 1.8, 5); ell(c, 0, -.6, 2.7, 2.7, '#1d1a16'); ell(c, 0, -.6, 2.1, 2.1, '#c99a5e'); }),
    candy: sprite(24, 30, c => { c.strokeStyle = 'rgba(40,40,40,.7)'; c.lineWidth = .8; [-8, 8].forEach(x => { c.beginPath(); c.moveTo(x, -4); c.lineTo(0, 9); c.stroke(); }); c.beginPath(); c.moveTo(-10, -3); c.quadraticCurveTo(0, -17, 10, -3); c.quadraticCurveTo(0, -7, -10, -3); c.closePath(); c.fillStyle = '#fff'; c.fill(); c.strokeStyle = '#1d1a16'; c.lineWidth = 1.2; c.stroke(); rr(c, -5, 7, 10, 6, 1, '#1d1a16'); rr(c, -4.2, 7.8, 8.4, 4.4, .8, '#c8322b'); }),
    bunker: sprite(68, 60, c => { ell(c, 2, 4, 31, 25, 'rgba(20,25,10,.45)'); rr(c, -28, -22, 56, 42, 10, '#23261f'); rr(c, -26, -20, 52, 38, 9, '#8f9284'); rr(c, -26, -20, 52, 15, 9, '#a9ac9d'); rr(c, -15, 5, 30, 8, 3, '#1c1d18'); [[-18, -10], [16, -12], [4, -6]].forEach(([x, y]) => ell(c, x, y, 5, 3, '#6d7a4c')); }),
    bridge: sprite(130, 64, c => { c.fillStyle = 'rgba(15,20,20,.35)'; c.fillRect(-58, 0, 120, 24); c.fillStyle = '#23261f'; c.fillRect(-62, -15, 124, 30); c.fillStyle = '#9c9483'; c.fillRect(-62, -13, 124, 26); c.fillStyle = '#6f6a5d'; c.fillRect(-62, -8, 124, 16); c.fillStyle = '#c9c2b0'; for (let x = -56; x < 60; x += 14) { c.fillRect(x, -13, 3, 5); c.fillRect(x, 8, 3, 5); } [-30, 30].forEach(x => { rr(c, x - 6, -21, 12, 42, 3, '#23261f'); rr(c, x - 4.5, -19.5, 9, 39, 2, '#857e6e'); }); c.fillStyle = '#6f6a5d'; c.fillRect(-62, -8, 124, 16); }),
    // Trucks drive down the screen, so the cab is at the bottom
    truck: sprite(34, 52, c => { ell(c, 3, 4, 11, 19, 'rgba(20,25,10,.4)'); c.rotate(Math.PI); rr(c, -9.5, -20, 19, 40, 3, '#1d1a16'); rr(c, -8, -8, 16, 26.5, 2, '#77765a'); c.strokeStyle = 'rgba(20,20,10,.4)'; c.lineWidth = 1; [-2, 5, 12].forEach(y => { c.beginPath(); c.moveTo(-8, y); c.lineTo(8, y); c.stroke(); }); rr(c, -7.5, -18.5, 15, 9, 2, '#5b5d47'); rr(c, -6, -13, 12, 3, 1, '#8fb0bb'); }),
    bomb: sprite(16, 34, c => { c.fillStyle = '#1d1a16'; c.fillRect(-6, 9, 12, 5); rr(c, -5, -14, 10, 25, 5, '#1d1a16'); rr(c, -3.8, -12.8, 7.6, 22.5, 3.8, '#6d7560'); c.fillStyle = '#d9a83a'; c.fillRect(-3.8, -7, 7.6, 2); }),
    ship: sprite(76, 214, c => { hull(c, 48, 200, '#a58f68', '#79868c'); rr(c, -13, -26, 26, 56, 4, '#20282c'); rr(c, -12, -25, 24, 54, 3, '#7d898e'); rr(c, -8, -18, 16, 14, 3, '#a7b1b5'); ell(c, 0, 8, 6, 7, '#20282c'); ell(c, 0, 24, 5, 6, '#20282c'); turret(c, -62, true); turret(c, -40, true); turret(c, 46, false); turret(c, 68, false); [-1, 1].forEach(q => [-14, 2, 18].forEach(y => rr(c, q * 17 - 3, y, 6, 6, 2, '#59656a'))); }),
    destroyer: sprite(48, 158, c => { hull(c, 28, 146, '#6d6a62', '#525c60'); rr(c, -7, -26, 14, 22, 3, '#20282c'); rr(c, -6, -25, 12, 20, 2, '#89949a'); ell(c, 0, 8, 4, 6, '#20282c'); ell(c, 0, 24, 4, 6, '#20282c'); turret(c, -44, true, .7); turret(c, 40, false, .7); turret(c, 54, false, .7); }),
    carrier: sprite(104, 268, c => { hull(c, 62, 256, '#3c464a', '#525c60'); rr(c, -29, -112, 58, 226, 6, '#1d1a16'); rr(c, -27.5, -110.5, 55, 223, 5, '#b18f5b'); c.strokeStyle = 'rgba(70,45,15,.3)'; c.lineWidth = .8; for (let y = -106; y < 112; y += 6) { c.beginPath(); c.moveTo(-27, y); c.lineTo(27, y); c.stroke(); } c.fillStyle = '#f1ead2'; c.fillRect(-1, -100, 2, 200); [-60, 6, 66].forEach(y => { c.strokeStyle = '#4c3a20'; c.lineWidth = 1.4; c.strokeRect(-12, y, 24, 22); }); rr(c, 21, -24, 15, 34, 3, '#20282c'); rr(c, 22.5, -22.5, 12, 31, 2, '#89949a'); ell(c, 29, 18, 5, 6, '#20282c'); }),
    strip: sprite(110, 330, c => { rr(c, -36, -160, 72, 320, 10, '#7f7a45'); rr(c, -32, -156, 64, 312, 8, '#a59a5c'); c.strokeStyle = 'rgba(80,70,30,.28)'; c.lineWidth = 3; [-14, 14].forEach(x => { c.beginPath(); c.moveTo(x, -150); c.lineTo(x, 150); c.stroke(); }); c.fillStyle = '#fff'; [-1, 1].forEach(q => { for (let y = -146; y < 150; y += 36) c.fillRect(q * 29 - 1.5, y, 3, 14); }); [[-46, -40], [-46, -12], [46, 30], [46, 58]].forEach(([x, y]) => { rr(c, x - 7, y - 9, 14, 18, 2, '#1d1a16'); rr(c, x - 6, y - 8, 12, 16, 1.5, '#8b8a5e'); c.fillStyle = '#c9c79a'; c.fillRect(x - 1, y - 8, 2, 16); }); }),
    torpedo: sprite(14, 36, c => { rr(c, -3.2, -15, 6.4, 28, 3.2, '#1d1a16'); rr(c, -2.2, -14, 4.4, 26, 2.2, '#9aa5aa'); rr(c, -2.2, -14, 4.4, 6, 2.2, '#c8322b'); c.fillStyle = '#1d1a16'; c.fillRect(-5, 11, 10, 2); }),
    clearing: sprite(110, 96, c => {
      ell(c, 0, 2, 50, 42, 'rgba(94,78,46,.9)'); ell(c, -4, 0, 42, 33, '#8a7449');
      [[-26, -10], [-8, -20], [16, -14], [28, 4], [10, 20], [-20, 16]].forEach(([x, y]) => { ell(c, x, y, 8, 6, '#b49a63'); ell(c, x + 1, y + 1, 5.6, 4, '#33271a'); });
      c.save(); c.rotate(-.2); c.fillStyle = '#f6f3ea'; c.fillRect(-9, -3.5, 18, 7); c.fillRect(-3.5, -9, 7, 18); c.restore();
    }),
    parcel: sprite(44, 44, c => { rr(c, -9, -8, 18, 16, 2, '#1d1a16'); rr(c, -7.8, -6.8, 15.6, 13.6, 1.5, '#c9a35e'); c.fillStyle = '#7d5a2b'; c.fillRect(-1.2, -6.8, 2.4, 13.6); c.fillRect(-7.8, -1.2, 15.6, 2.4); }),
    chute: sprite(44, 44, c => { ell(c, 0, 0, 19.5, 19.5, '#1d1a16'); ell(c, 0, 0, 18, 18, '#f4f1e6'); c.strokeStyle = 'rgba(60,60,60,.45)'; c.lineWidth = 1; for (let i = 0; i < 8; i++) { const a = i / 8 * 6.283; c.beginPath(); c.moveTo(0, 0); c.lineTo(Math.cos(a) * 18, Math.sin(a) * 18); c.stroke(); } ell(c, 0, 0, 3, 3, '#8b8b85'); }),
    dot: sprite(32, 32, c => ell(c, 0, 0, 15, 15, '#fff')),
    bullet: sprite(16, 16, c => { ell(c, 0, 0, 6.6, 6.6, '#3a0d0a'); ell(c, 0, 0, 5.2, 5.2, '#ff4a2e'); ell(c, 0, 0, 2.6, 2.6, '#fff3d0'); }),
    crate: sprite(30, 30, c => { rr(c, -12, -12, 24, 24, 3, '#1b2c40'); rr(c, -10.5, -10.5, 21, 21, 2, '#f4f1e6'); c.fillStyle = '#c8322b'; [-5, 0, 5].forEach(x => { c.beginPath(); c.moveTo(x - 1.6, 6); c.lineTo(x - 1.6, -3); c.lineTo(x, -7); c.lineTo(x + 1.6, -3); c.lineTo(x + 1.6, 6); c.fill(); }); }),
    repair: sprite(30, 30, c => { rr(c, -12, -12, 24, 24, 3, '#1b2c40'); rr(c, -10.5, -10.5, 21, 21, 2, '#f4f1e6'); c.fillStyle = '#24508f'; c.fillRect(-2.5, -7, 5, 14); c.fillRect(-7, -2.5, 14, 5); }),
    cloud: sprite(240, 130, c => { c.filter = 'blur(7px)'; [[-60, 10, 42, 24], [-15, -6, 50, 34], [40, 6, 48, 28], [75, 18, 26, 16]].forEach(a => ell(c, ...a, 'rgba(255,255,255,.85)')); })
  }; };

  // ---- Ground: painted one 480px tile at a time, further along = closer to the front
  const TH = 480;
  const mix = (a, b, t) => { const p = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)), A = p(a), B = p(b); return `rgb(${A.map((v, i) => Math.round(v + (B[i] - v) * t))})`; };
  const ramp = (y, a, b) => Math.min(1, Math.max(0, (y - a) / (b - a)));
  const FIELDS = ['#8ea04d', '#a9ac58', '#6f8f47', '#c2ae5e', '#7d9a50'], AUTUMN = ['#a89a52', '#b98f4c', '#8a8a48', '#c6a75c', '#97804a'];
  // Missions can outlast their painted ground, so tiles from..last repeat for ever.
  // mud says how torn up the ground is at each distance, from 0 (farmland) to 1 (no man's land). It must match where the tiles join up.
  const wave = (y, n) => Math.sin(y / (TH * n) * Math.PI * 2);
  const LANDS = {
    st_mihiel: { seed: 40, from: 14, last: 16, base: ['#7c9448', '#7d6442'], fields: FIELDS, trees: 26, mud: y => ramp(y, 900, 1700) * (1 - ramp(y, 5200, 6100)) },
    balloon_line: { seed: 140, from: 2, last: 9, base: ['#83924c', '#7a6546'], fields: AUTUMN, trees: 26, mud: y => .5 + .5 * wave(y, 8) },
    argonne: { seed: 240, from: 2, last: 9, base: ['#59632f', '#59632f'], woods: 120, stream: true, mud: () => 0 },
    meuse: { seed: 340, from: 2, last: 9, base: ['#8d8c4c', '#7d6a48'], fields: AUTUMN, trees: 34, river: 6, mud: y => .4 + .4 * wave(y, 8) }
  };
  // The coast of Oahu: land to the left of this line, harbor to the right
  const coast = y => 186 + 24 * wave(y, 4) + 9 * wave(y, 1);
  const PALMS = [['#2f5a2c', '#5c8f3c'], ['#37632f', '#6fa045'], ['#2b4f2c', '#4f7f3a']], CANE = ['#8fae4a', '#7a9c42', '#a4b85a', '#6b8f3e', '#b39a5a'];
  Object.assign(LANDS, {
    oahu: { seed: 440, from: 2, last: 9, base: ['#7c9a45', '#7c9a45'], kind: 'coast', mud: () => 0 },
    pacific: { seed: 540, from: 2, last: 9, base: ['#2f7396', '#2f7396'], kind: 'sea', mud: () => 0 },
    ridge: { seed: 640, from: 2, last: 9, base: ['#3f6130', '#3f6130'], kind: 'ridge', mud: () => 0 }
  });
  // Germany from high up: small fields, dark woods and a winding river
  const HIGH = ['#8f9a55', '#a59a5a', '#7a8d4c', '#b0925a', '#6c8047'], LATE = ['#8b8a62', '#9c9474', '#7a8260', '#a08d6c', '#6f7a5c'], HEDGED = ['#7fa04a', '#93ad55', '#6d9145', '#a6b160', '#84a24e'];
  Object.assign(LANDS, {
    schweinfurt: { seed: 740, from: 2, last: 9, base: ['#7f8a4c', '#7f8a4c'], kind: 'high', fields: HIGH, mud: () => 0 },
    berlin: { seed: 840, from: 2, last: 9, base: ['#7c7e5a', '#7c7e5a'], kind: 'high', fields: LATE, lakes: true, mud: () => 0 },
    normandy: { seed: 940, from: 2, last: 9, base: ['#5f8140', '#5f8140'], kind: 'bocage', fields: HEDGED, mud: () => 0 },
    gulf: { seed: 1040, from: 2, last: 9, base: ['#2f8099', '#2f8099'], kind: 'sea', islets: true, mud: () => 0 }
  });
  // Korea: rice fields along the Naktong, the snowbound pass below Chosin, and the brown hills near the Yalu
  const RICE = ['#7f9a4c', '#92a85a', '#6f8c48', '#a9a864', '#87a057'], DRY = ['#a08d68', '#ab9a76', '#93845f', '#8a8463', '#b0a27e'];
  Object.assign(LANDS, {
    naktong: { seed: 1140, from: 2, last: 9, base: ['#7a8a4e', '#7a8a4e'], kind: 'high', fields: RICE, hills: ['#6d7a45', '#93a062'], mud: () => 0 },
    chosin: { seed: 1240, from: 2, last: 9, base: ['#dfe7ec', '#dfe7ec'], kind: 'snow', mud: () => 0 },
    yalu: { seed: 1340, from: 2, last: 9, base: ['#94875f', '#94875f'], kind: 'high', fields: DRY, hills: ['#85774f', '#b3a57c'], mud: () => 0 }
  });
  // Vietnam: the rice fields around Hanoi, and thick jungle with a brown river
  const PADDY = ['#6f9b4a', '#82ab54', '#5f8c48', '#5c8f7a', '#94b05c'], JUNGLE = [['#24502a', '#3f7a38'], ['#2b5a2c', '#4b8a3e'], ['#1f4528', '#356b36'], ['#35632c', '#5d9440']];
  Object.assign(LANDS, {
    delta: { seed: 1740, from: 2, last: 9, base: ['#6b9148', '#6b9148'], kind: 'high', fields: PADDY, lakes: true, mud: () => 0 },
    jungle: { seed: 1840, from: 2, last: 9, base: ['#2c5a30', '#2c5a30'], woods: 170, trees4: JUNGLE, stream: ['#4b6b34', '#7a6a44', '#94815a'], mud: () => 0 }
  });
  // The Cold War: Soviet Central Asia, the cane fields of Cuba, and the Mojave Desert
  const STEPPE = ['#a59b68', '#b1a674', '#978f60', '#a3a06c', '#bbae80'], CUBA = ['#7fa844', '#93b552', '#6c9440', '#a8bd5e', '#b0714a'];
  Object.assign(LANDS, {
    steppe: { seed: 1440, from: 2, last: 9, base: ['#a39966', '#a39966'], kind: 'high', fields: STEPPE, hills: ['#968a5c', '#bcb184'], lakes: true, mud: () => 0 },
    cuba: { seed: 1540, from: 2, last: 9, base: ['#7a9a45', '#7a9a45'], kind: 'bocage', fields: CUBA, palms: true, mud: () => 0 },
    mojave: { seed: 1640, from: 2, last: 9, base: ['#c9a877', '#c9a877'], kind: 'desert', mud: () => 0 }
  });
  // Panama's coast, the city and desert of Iraq, and the wooded hills and fields of the Balkans
  const HOT = ['#6d9145', '#7ba04c', '#5f863f', '#86a957', '#739a4a'], DUST = ['#a08f6a', '#b09d75', '#91835f', '#8f9462', '#a99a78'], HILLY = ['#6f9450', '#7fa35a', '#648a48', '#93a75c', '#5b7f45'];
  Object.assign(LANDS, {
    panama: { seed: 1940, from: 2, last: 9, base: ['#5f8a42', '#5f8a42'], kind: 'high', fields: HOT, lakes: true, mud: () => 0 },
    baghdad: { seed: 2040, from: 2, last: 9, base: ['#978663', '#978663'], kind: 'high', fields: DUST, towns: 9, mud: () => 0 },
    iraq: { seed: 2140, from: 2, last: 9, base: ['#cdb184', '#cdb184'], kind: 'desert', mud: () => 0 },
    bosnia: { seed: 2240, from: 2, last: 9, base: ['#5f8447', '#5f8447'], kind: 'high', fields: HILLY, hills: ['#4f7340', '#76985a'], forest: 9, mud: () => 0 },
    serbia: { seed: 2340, from: 2, last: 9, base: ['#76904c', '#76904c'], kind: 'high', fields: HEDGED, towns: 4, mud: () => 0 },
    afghan: { seed: 2440, from: 2, last: 9, base: ['#ab966e', '#ab966e'], kind: 'high', fields: ['#a8946c', '#b09b72', '#a08c65', '#ad986f', '#9b8a62'], hills: ['#8f7a56', '#c4ae84'], towns: 0, mud: () => 0 },
    highland: { seed: 2540, from: 2, last: 9, base: ['#5d7350', '#5d7350'], kind: 'high', fields: ['#647a55', '#6b815a', '#5a704e', '#70855f', '#617751'], hills: ['#4c6146', '#7f9270'], forest: 7, towns: 0, lakes: true, mud: () => 0 }
  });
  function desertFeatures(r, y0) {
    const out = [], spot = () => [r() * W, y0 + r() * TH];
    for (let k = 0; k < 26; k++) { const [x, y] = spot(); out.push({ z: 0, k: 'dune', x, y, r: 30 + r() * 60, c: ['#d2b385', '#bf9c6b', '#c7a16e'][r() * 3 | 0] }); }
    if (r() < .45) { const [x, y] = spot(); out.push({ z: 1, k: 'dune', x, y, r: 70 + r() * 40, c: '#e6d9bd' }); }
    for (let k = 0; k < 7; k++) { const [x, y] = spot(); out.push({ z: 2, k: 'hill', x, y, r: 22 + r() * 34, c: ['#a47d54', '#c09a6c'] }); }
    for (let k = 0; k < 70; k++) { const [x, y] = spot(); out.push({ z: 4, k: 'tree', x, y, r: 1.6 + r() * 2, c: ['#74794a', '#959a63'] }); }
    return out;
  }
  const gorge = y => 180 + 30 * wave(y, 4) + 12 * wave(y, 2);
  // Steep snowy slopes on both sides of one narrow road
  function snowFeatures(r, y0) {
    const out = [];
    for (let k = 0; k < 46; k++) { const y = y0 + r() * TH, side = r() < .5 ? -1 : 1, x = gorge(y) + side * (78 + r() * 150); out.push({ z: 2, k: 'crag', x, y, r: 14 + r() * 26, side }); }
    for (let k = 0; k < 60; k++) { const y = y0 + r() * TH, side = r() < .5 ? -1 : 1, x = gorge(y) + side * (62 + r() * r() * 170); out.push({ z: 4, k: 'tree', x, y, r: 4 + r() * 5, c: ['#3f5a50', '#a9bdbd'] }); }
    return out;
  }
  const winding = y => 110 + 60 * wave(y, 8) + 26 * wave(y, 2);
  const lane = y => 180 + 26 * wave(y, 4);
  // The Normandy beach: sea behind the start, then sand, then hedgerows
  const BEACH = 300;
  function europeFeatures(land, r, y0) {
    const out = [], spot = () => [r() * W, y0 + r() * TH], high = land.kind === 'high';
    const w = high ? 60 : 88, h = high ? 40 : 80, clear = (x, y, gap) => high ? Math.abs(x - winding(y)) > gap : Math.abs(x - lane(y)) > gap && y > BEACH + 60;
    for (let k = 0; k * h < TH; k++) for (let q = -1; q * w < W; q++) {
      const x = q * w + (k % 2) * w * .4, y = y0 + k * h; if (!high && y < BEACH + 40) continue;
      out.push({ z: 0, k: 'field', x: x + 1.5, y: y + 1.5, c: land.fields[r() * 5 | 0], a: r() * 3.1, m: 0, w: w - 3, h: h - 3 });
      if (!high) for (let t = 0; t < 9; t++) { const e = t < 5 ? [x + t * w / 5, y] : [x, y + (t - 4) * h / 5]; if (clear(e[0], e[1], 26) && r() < .86) out.push({ z: 4, k: 'tree', x: e[0] + r() * 5, y: e[1] + r() * 5, r: 6 + r() * 4, c: land.palms ? PALMS[r() * 3 | 0] : WOODS[r() < .7 ? 0 : 4] }); }
    }
    if (high) for (let g = 0; g < (land.forest || 4); g++) { const [x, y] = spot(); for (let t = 0; t < 16; t++) { const a = x + (r() - .5) * 90, b = y + (r() - .5) * 60; if (clear(a, b, 24)) out.push({ z: 4, k: 'tree', x: a, y: b, r: 4 + r() * 4, c: WOODS[r() < .6 ? 4 : 0] }); } }
    if (high) for (let g = 0; g < (land.towns ?? 2); g++) { const [x, y] = spot(); for (let t = 0; t < 7; t++) { const a = x + (r() - .5) * 62, b = y + (r() - .5) * 46; if (clear(a, b, 24)) out.push({ z: 5, k: 'house', x: a, y: b, a: r() * 3, w: 9 + r() * 5, s: .5 }); } }
    if (land.hills) for (let g = 0; g < 5; g++) { const [x, y] = spot(); if (clear(x, y, 60)) out.push({ z: 2, k: 'hill', x, y, r: 30 + r() * 30, c: land.hills }); }
    if (land.lakes && r() < .5) { const [x, y] = spot(); if (Math.abs(x - winding(y)) > 80) out.push({ z: 1, k: 'lake', x, y, r: 34 + r() * 20 }); }
    if (!high && y0 > BEACH) for (let g = 0; g < 2; g++) { const [x, y] = spot(); if (clear(x, y, 40)) out.push({ z: 5, k: 'house', x, y, a: (r() - .5) * .5, w: 18 + r() * 8 }); }
    if (!high && !land.palms) for (let g = 0; g < 7; g++) { const [x, y] = spot(); if (clear(x, y, 20) || y > BEACH - 90 && y < BEACH + 40) out.push({ z: 2, k: 'crater', x, y, r: 5 + r() * 8, wet: false }); }
    return out;
  }
  const spine = y => 180 + 44 * wave(y, 4) + 16 * wave(y, 2);
  function pacificFeatures(land, r, y0) {
    const out = [], spot = () => [r() * W, y0 + r() * TH];
    if (land.kind !== 'ridge') for (let k = 0; k < (land.kind === 'sea' ? 60 : 34); k++) { const [x, y] = spot(); if (land.kind === 'sea' || x > coast(y) + 34) out.push({ z: 1, k: 'crest', x, y, w: 6 + r() * 16, a: .12 + r() * .3 }); }
    if (land.kind === 'coast') {
      for (let k = 0; k < 7; k++) for (let q = 0; q < 2; q++) { const x = q * 84 - 10 + r() * 8, y = y0 + k * 70 + r() * 8; if (x + 80 < coast(y) - 14 && x + 80 < coast(y + 64) - 14) out.push({ z: 0, k: 'field', x, y, c: CANE[r() * 5 | 0], a: r() * 3.1, m: 0, w: 74 + r() * 10, h: 62 + r() * 6 }); }
      for (let k = 0; k < 34; k++) { const [x, y] = spot(); if (x < coast(y) - 16) out.push({ z: 4, k: 'tree', x, y, r: 6 + r() * 6, c: PALMS[r() * 3 | 0] }); }
      for (let h = 0; h < 3; h++) out.push({ z: 5, k: 'house', x: 24 + r() * 96, y: y0 + 120 + r() * 240, a: (r() - .5) * .4, w: 18 + r() * 10 });
    }
    if (land.islets && r() < .6) out.push({ z: 2, k: 'islet', x: 30 + r() * 90, y: y0 + 120 + r() * 240, r: 26 + r() * 22 });
    if (land.kind === 'ridge') {
      for (let k = 0; k < 150; k++) { const [x, y] = spot(); if (Math.abs(x - spine(y)) > 74 + r() * 14) out.push({ z: 4, k: 'tree', x, y, r: 8 + r() * 9, c: PALMS[r() * 3 | 0] }); }
      for (let k = 0; k < 16; k++) { const [x, y] = spot(); if (Math.abs(x - spine(y)) < 90) out.push({ z: 2, k: 'crater', x, y, r: 5 + r() * 9, wet: false }); }
    }
    return out;
  }
  const WOODS = [['#3c5a2c', '#5b7f3b'], ['#4a5f2b', '#728a3c'], ['#8a5a24', '#bd8436'], ['#7d3f22', '#ad6233'], ['#2f4a2b', '#48693a']];
  function features(land, i) {
    const mud = land.mud, n = land.last - land.from + 1, src = i > land.last ? land.from + (i - land.from) % n : i;
    const r = rng(src + land.seed), out = [], y0 = i * TH;
    if (land.kind === 'high' || land.kind === 'bocage') return europeFeatures(land, r, y0);
    if (land.kind === 'desert') return desertFeatures(r, y0);
    if (land.kind === 'snow') return snowFeatures(r, y0);
    if (land.kind) return pacificFeatures(land, r, y0);
    if (land.woods) {
      for (let k = 0; k < land.woods; k++) { const x = r() * W, y = y0 + r() * TH, P = land.trees4 || WOODS, c = P[r() * P.length | 0]; if (Math.abs(x - bed(y)) > 26) out.push({ z: 4, k: 'tree', x, y, r: 9 + r() * 10, c }); }
      if (!land.trees4) for (let k = 0; k < 5; k++) out.push({ z: 2, k: 'crater', x: r() * W, y: y0 + r() * TH, r: 7 + r() * 9, wet: false });
      return out;
    }
    if (land.river !== undefined && src === land.river) out.push({ z: 3.5, k: 'river', x: 0, y: y0 + 240, s: 2 });
    for (let k = 0; k < 7; k++) for (let q = 0; q < 3; q++) { const y = y0 + k * 70 + r() * 10, m = mud(y); if (r() > m * 1.15) out.push({ z: 0, x: q * 124 + r() * 14, y, k: 'field', c: land.fields[r() * 5 | 0], a: r() * 3.1, m, w: 112 + r() * 16, h: 62 + r() * 12 }); }
    for (let k = 0; k < land.trees; k++) { const x = r() * W, y = y0 + r() * TH, m = mud(y); if (src === land.river && Math.abs(y - y0 - 240) < 76) continue; if (r() < m) out.push({ z: 2, k: 'crater', x, y, r: 6 + r() * r() * 24, wet: r() < .3 }); else if (r() < .7) out.push({ z: 4, k: 'tree', x: r() < .5 ? x : (r() * 3 | 0) * 124 + r() * 10, y, r: 7 + r() * 7, c: land.fields === FIELDS ? WOODS[0] : WOODS[r() * 4 | 0] }); }
    const m = mud(y0 + 200);
    if (m > .5) { out.push({ z: 3, k: 'trench', x: 0, y: y0 + 130 + r() * 60, s: r() * 9 }); out.push({ z: 3, k: 'wire', x: 0, y: y0 + 250 + r() * 40, s: r() * 9 }); }
    else if (src !== land.river) for (let h = 0; h < 4; h++) out.push({ z: 5, k: 'house', x: 40 + r() * 280, y: y0 + 160 + r() * 120, a: (r() - .5) * .7, ruin: m > .15, w: 20 + r() * 12 });
    return out;
  }
  // The middle of the forest stream
  const bed = y => 180 + 70 * wave(y, 4) + 34 * wave(y, 1);
  function paint(c, f) {
    const y = -f.y;
    if (f.k === 'field') { c.save(); c.globalAlpha = 1 - f.m * .8; rr(c, f.x, y - f.h, f.w, f.h, 3, f.c); c.clip(); c.translate(f.x + f.w / 2, y - f.h / 2); c.rotate(f.a); c.strokeStyle = 'rgba(40,50,10,.16)'; c.lineWidth = 2; for (let i = -80; i < 80; i += 7) { c.beginPath(); c.moveTo(i, -80); c.lineTo(i, 80); c.stroke(); } c.restore(); }
    else if (f.k === 'crater') { ell(c, f.x, y, f.r, f.r * .88, 'rgba(190,160,112,.55)'); ell(c, f.x + f.r * .08, y + f.r * .08, f.r * .8, f.r * .68, '#4f3d28'); ell(c, f.x + f.r * .16, y + f.r * .16, f.r * .56, f.r * .46, f.wet ? '#5f7780' : '#3b2d1d'); }
    else if (f.k === 'tree') { ell(c, f.x + 5, y + 7, f.r, f.r * .9, 'rgba(20,30,10,.35)'); ell(c, f.x, y, f.r, f.r * .95, f.c[0]); ell(c, f.x - f.r * .25, y - f.r * .28, f.r * .62, f.r * .56, f.c[1]); }
    else if (f.k === 'crag') { const s = f.side, p = (pts, col) => { c.fillStyle = col; c.beginPath(); pts.forEach(([a, b]) => c.lineTo(f.x + a * f.r, y + b * f.r)); c.fill(); }; p([[-1, .7], [-.3, -.8], [.2, -1], [1, .6], [.2, .9]], '#c3d0d8'); p([[-.3 * s, -.8], [.2 * s, -1], [1 * s, .6], [.1 * s, .75]], '#8d9ca6'); p([[.2 * s, -.5], [.75 * s, .45], [.25 * s, .5]], '#6c7a83'); }
    else if (f.k === 'dune') ell(c, f.x, y, f.r, f.r * .5, f.c);
    else if (f.k === 'hill') { ell(c, f.x + 6, y + 8, f.r, f.r * .62, 'rgba(40,40,20,.22)'); ell(c, f.x, y, f.r, f.r * .62, f.c[0]); ell(c, f.x - f.r * .2, y - f.r * .16, f.r * .62, f.r * .32, f.c[1]); }
    else if (f.k === 'lake') { ell(c, f.x, y, f.r * 1.08, f.r * .72, '#5f6a48'); ell(c, f.x, y, f.r, f.r * .64, '#56798a'); ell(c, f.x - 4, y - 3, f.r * .7, f.r * .4, '#648a9b'); }
    else if (f.k === 'islet') { [[1.5, .24], [1.25, .4]].forEach(([k, a]) => ell(c, f.x, y, f.r * k, f.r * k * .8, `rgba(120,205,205,${a})`)); ell(c, f.x, y, f.r, f.r * .78, '#d9c890'); ell(c, f.x, y, f.r * .82, f.r * .6, '#6d9145'); [[-.3, -.2], [.3, .1], [-.05, .25], [.1, -.3]].forEach(([p, q]) => { ell(c, f.x + p * f.r + 2, y + q * f.r + 3, f.r * .26, f.r * .24, 'rgba(20,30,10,.35)'); ell(c, f.x + p * f.r, y + q * f.r, f.r * .26, f.r * .24, '#37632f'); }); }
    else if (f.k === 'crest') { c.strokeStyle = `rgba(225,242,248,${f.a})`; c.lineWidth = 1.6; c.lineCap = 'round'; c.beginPath(); c.moveTo(f.x - f.w / 2, y); c.quadraticCurveTo(f.x, y - 4, f.x + f.w / 2, y); c.stroke(); }
    else if (f.k === 'river') { const run = (w, col) => { c.lineWidth = w; c.strokeStyle = col; c.beginPath(); for (let x = -20; x <= W + 20; x += 10) c.lineTo(x, y + Math.sin(x / 70 + f.s) * 20); c.stroke(); }; run(92, '#6f6a3c'); run(80, '#4d7486'); run(56, '#5f8a9b'); c.fillStyle = '#3a2f22'; c.fillRect(236, y - 62, 26, 124); c.fillStyle = '#a89a80'; c.fillRect(239, y - 62, 20, 124); }
    else if (f.k === 'house') { c.save(); c.translate(f.x, y); c.rotate(f.a); if (f.s) c.scale(1, f.s); c.fillStyle = 'rgba(20,20,10,.35)'; c.fillRect(-f.w / 2 + 6, -7, f.w, 24); if (f.ruin) { c.fillStyle = '#8d8069'; c.fillRect(-f.w / 2, -11, f.w, 22); c.fillStyle = '#4a3d2e'; c.fillRect(-f.w / 2 + 3, -8, f.w - 9, 14); } else { c.fillStyle = '#b5553a'; c.fillRect(-f.w / 2, -11, f.w, 11); c.fillStyle = '#8b3b28'; c.fillRect(-f.w / 2, 0, f.w, 11); c.fillStyle = '#d98a68'; c.fillRect(-f.w / 2, -1, f.w, 1.5); } c.restore(); }
    else { const zig = o => { c.beginPath(); for (let x = -20, n = 0; x <= W + 20; x += 24, n++) c.lineTo(x, y + o + (n % 2 ? 9 : -9) + Math.sin(x / 60 + f.s) * 16); c.stroke(); }; c.lineJoin = 'round';
      if (f.k === 'trench') { c.lineWidth = 17; c.strokeStyle = '#a88d5f'; zig(0); c.lineWidth = 10; c.strokeStyle = '#33271a'; zig(1); c.lineWidth = 3; c.strokeStyle = '#6b5434'; zig(3); }
      else { c.lineWidth = 1.2; c.strokeStyle = 'rgba(35,28,20,.75)'; zig(0); zig(5); c.setLineDash([2, 7]); c.lineWidth = 6; zig(2); c.setLineDash([]); } }
  }
  function tile(name, i) {
    const land = LANDS[name];
    const cv = document.createElement('canvas'); cv.width = W * 2; cv.height = TH * 2; const c = cv.getContext('2d'); c.scale(2, 2);
    const g = c.createLinearGradient(0, 0, 0, TH); for (let k = 0; k <= 4; k++) g.addColorStop(k / 4, mix(...land.base, land.mud(i * TH + TH * (1 - k / 4)))); c.fillStyle = g; c.fillRect(0, 0, W, TH);
    c.translate(0, (i + 1) * TH);                       // tile covers world y from i*TH up to (i+1)*TH
    if (land.stream) for (const [w, col] of [[30, land.stream[0] || '#6d6338'], [20, land.stream[1] || '#4b6f78'], [12, land.stream[2] || '#6a949c']]) { c.lineWidth = w; c.lineJoin = 'round'; c.strokeStyle = col; c.beginPath(); for (let y = i * TH - 40; y <= (i + 1) * TH + 40; y += 10) c.lineTo(bed(y), -y); c.stroke(); }
    const band = (left, right, col) => { c.fillStyle = col; c.beginPath(); for (let y = i * TH - 40; y <= (i + 1) * TH + 40; y += 8) c.lineTo(left(y), -y); for (let y = (i + 1) * TH + 40; y >= i * TH - 40; y -= 8) c.lineTo(right(y), -y); c.fill(); };
    const edge = () => W + 20, over = [];   // over: rivers and roads, painted after the fields
    if (land.kind === 'coast') [[-10, '#d9c890'], [2, '#6fb3b4'], [16, '#3f8ea3'], [34, '#2f7a96']].forEach(([d, col]) => band(y => coast(y) + d, edge, col));
    if (land.kind === 'ridge') [[82, '#5b7a37'], [66, '#8c9a4d'], [44, '#a3a857']].forEach(([d, col]) => band(y => spine(y) - d, y => spine(y) + d, col));
    if (land.kind === 'high') [[15, '#66703f'], [11, '#4d7486'], [6, '#5f8a9b']].forEach(([d, col]) => over.push(() => band(y => winding(y) - d, y => winding(y) + d, col)));
    if (land.kind === 'snow') [[58, '#eef3f6'], [40, '#d3dde3'], [11, '#a7a79f'], [8, '#bdbab0']].forEach(([d, col]) => over.push(() => band(y => gorge(y) - d, y => gorge(y) + d, col)));
    if (land.kind === 'bocage') {
      [[13, '#b7a271'], [9, '#cbb787']].forEach(([d, col]) => over.push(() => band(y => lane(y) - d, y => lane(y) + d, col)));
      const shore = (y0, col) => over.push(() => { c.fillStyle = col; c.beginPath(); for (let x = -10; x <= W + 10; x += 10) c.lineTo(x, -(y0 + 7 * Math.sin(x / 38))); c.lineTo(W + 10, 900); c.lineTo(-10, 900); c.fill(); });
      if (i * TH < BEACH + 60) { shore(BEACH + 40, '#b9b27a'); shore(BEACH + 26, '#dccb95'); shore(BEACH - 90, '#8fc0bd'); shore(BEACH - 108, '#4f93a3'); shore(BEACH - 134, '#397d95'); }
    }
    let ground = over.length > 0;
    [...features(land, i - 1), ...features(land, i), ...features(land, i + 1)].sort((a, b) => a.z - b.z).forEach(f => { if (ground && f.z >= 2) { over.forEach(d => d()); ground = false; } paint(c, f); });
    return cv;
  }
  // The flooded islands, one map cut into 4 by 4 squares. The three big islands are where the crews wait.
  let isles;
  function chart(i) {
    const SIZE = 1920, T = 480, K = 1.5, cv = document.createElement('canvas'); cv.width = cv.height = T * K; const c = cv.getContext('2d');
    if (!isles) {
      let s = 90210; const r = () => (s = (s * 16807) % 2147483647) / 2147483647; isles = [];
      const add = (x, y, size, home) => { const n = 22, pts = [], a0 = r() * 6; for (let k = 0; k < n; k++) { const a = k / n * 6.283; pts.push([Math.cos(a), Math.sin(a) * .88, 1 + .17 * Math.sin(a * 2 + a0) + .1 * Math.sin(a * 5 + a0 * 2)]); }
        const trees = [], houses = []; for (let k = 0; k < size * (home ? .5 : .42); k++) { const a = r() * 6.283, d = Math.sqrt(r()) * size * .74; if (!home || d > 78) trees.push([x + Math.cos(a) * d, y + Math.sin(a) * d * .86, 6 + r() * 7, r()]); }
        for (let k = 0; k < (size > 90 ? 6 : 2); k++) { const a = r() * 6.283, d = size * (1.12 + r() * .22); houses.push([x + Math.cos(a) * d, y + Math.sin(a) * d * .88, r() * 3, r()]); }
        isles.push({ x, y, size, pts, trees, houses, home }); };
      [[330, 480], [1580, 560], [880, 1620]].forEach(([x, y]) => add(x, y, 185, true));
      for (let tries = 0; tries < 900 && isles.length < 30; tries++) { const x = 60 + r() * 1800, y = 60 + r() * 1800, size = 36 + r() * r() * 110; if (isles.every(o => Math.hypot(o.x - x, o.y - y) > (o.size + size) * 1.35)) add(x, y, size, false); }
      isles.waves = []; for (let k = 0; k < 620; k++) isles.waves.push([r() * SIZE, r() * SIZE, 9 + r() * 17]);
    }
    c.scale(K, K); c.translate(-(i % 4) * T, -(i / 4 | 0) * T); c.fillStyle = '#2c7d96'; c.fillRect(0, 0, SIZE, SIZE);
    const blob = (o, k, col) => { c.fillStyle = col; c.beginPath(); const at = q => { const [a, b, d] = o.pts[(q + o.pts.length) % o.pts.length]; return [o.x + a * d * o.size * k, o.y + b * d * o.size * k]; }; let [px, py] = at(-1), [qx, qy] = at(0); c.moveTo((px + qx) / 2, (py + qy) / 2); for (let q = 0; q < o.pts.length; q++) { const [ax, ay] = at(q), [bx, by] = at(q + 1); c.quadraticCurveTo(ax, ay, (ax + bx) / 2, (ay + by) / 2); } c.fill(); };
    isles.forEach(o => blob(o, 1.42, '#358ba2')); isles.forEach(o => blob(o, 1.2, '#56aab6'));
    c.strokeStyle = 'rgba(255,255,255,.22)'; c.lineWidth = 1.6; isles.waves.forEach(([x, y, w]) => { c.beginPath(); c.moveTo(x - w, y); c.quadraticCurveTo(x - w / 2, y - 4, x, y); c.quadraticCurveTo(x + w / 2, y + 4, x + w, y); c.stroke(); });
    isles.forEach(o => {
      o.houses.forEach(([x, y, a, v]) => { c.save(); c.translate(x, y); c.rotate(a); c.fillStyle = 'rgba(255,255,255,.35)'; c.fillRect(-15, -11, 30, 22); c.fillStyle = v < .5 ? '#a8594a' : '#8e8f93'; c.fillRect(-12, -8, 24, 16); c.fillStyle = 'rgba(0,0,0,.2)'; c.fillRect(-12, 0, 24, 8); c.restore(); });
      blob(o, 1.03, 'rgba(255,255,255,.75)'); blob(o, 1, '#dcc993'); blob(o, .86, '#7da456'); blob(o, .66, '#8db463');
      if (o.home) { c.fillStyle = '#c9b98a'; c.beginPath(); c.arc(o.x, o.y, 70, 0, 6.3); c.fill(); c.strokeStyle = '#fff'; c.lineWidth = 4; c.beginPath(); c.arc(o.x, o.y, 58, 0, 6.3); c.stroke(); }
      o.trees.forEach(([x, y, d, v]) => { c.fillStyle = 'rgba(20,40,20,.35)'; c.beginPath(); c.arc(x + d * .4, y + d * .6, d, 0, 6.3); c.fill(); c.fillStyle = v < .5 ? '#3f7a45' : '#4e8a4a'; c.beginPath(); c.arc(x, y, d, 0, 6.3); c.fill(); c.fillStyle = 'rgba(255,255,255,.16)'; c.beginPath(); c.arc(x - d * .3, y - d * .35, d * .5, 0, 6.3); c.fill(); });
    });
    return cv;
  }
  // Other open maps, cut into squares of 480 by 480 like the islands. across is how many squares wide each is.
  const MAPS = { city: { across: 4, count: 16 }, desert_future: { across: 3, count: 12 }, ice: { across: 4, count: 16 }, orbit: { across: 4, count: 16 }, moon: { across: 4, count: 16 }, deep: { across: 4, count: 16 }, front: { across: 4, count: 16 } }, drawn = {};
  function map(name, i) {
    const T = 480, K = 1.5, { across, count } = MAPS[name], SW = across * T, SH = count / across * T;
    const cv = document.createElement('canvas'); cv.width = cv.height = T * K; const c = cv.getContext('2d');
    if (!drawn[name]) {   // draw the list of shapes once, so that they match where the squares meet
      const list = drawn[name] = [], r = rng(name.length * 31), box = (x, y, w, h, col, round = 0) => list.push(c => { c.fillStyle = col; c.beginPath(); c.roundRect(x, y, w, h, round); c.fill(); }), dot = (x, y, a, b, col) => list.push(c => { c.fillStyle = col; c.beginPath(); c.ellipse(x, y, a, b, 0, 0, 7); c.fill(); });
      const tree = (x, y, d) => { dot(x + d * .35, y + d * .5, d, d, 'rgba(20,40,20,.3)'); dot(x, y, d, d, r() < .5 ? '#4b7f4c' : '#5b9155'); dot(x - d * .3, y - d * .3, d * .45, d * .45, 'rgba(255,255,255,.15)'); };
      const blob = (x, y, w, h, col, seed) => list.push(c => { const n = 14, p = k => { const a = k / n * 6.283, q = 1 + .16 * Math.sin(a * 2 + seed) + .1 * Math.sin(a * 3 + seed * 2.3); return [x + Math.cos(a) * w * q, y + Math.sin(a) * h * q]; }; c.fillStyle = col; c.beginPath(); let [ax, ay] = p(-1), [bx, by] = p(0); c.moveTo((ax + bx) / 2, (ay + by) / 2); for (let k = 0; k < n; k++) { const [qx, qy] = p(k), [sx, sy] = p(k + 1); c.quadraticCurveTo(qx, qy, (qx + sx) / 2, (qy + sy) / 2); } c.fill(); });
      if (name === 'city') {
        box(0, 0, SW, SH, '#7d8389');
        for (let k = 0; k <= 8; k++) for (let q = 0; q < SW; q += 34) { box(k * 240 - 1.2, q, 2.4, 16, '#d9d4c0'); box(q, k * 240 - 1.2, 16, 2.4, '#d9d4c0'); }
        const base = [[1, 1], [6, 1], [1, 6], [6, 6]];
        for (let a = 0; a < 8; a++) for (let b = 0; b < 8; b++) {
          const x = a * 240 + 24, y = b * 240 + 24; box(x, y, 192, 192, '#b4b5ae', 10);
          if (base.some(([u, v]) => u === a && v === b)) { box(x + 8, y + 8, 176, 176, '#8e8a86', 8); for (let k = 0; k < 9; k++) dot(x + 20 + r() * 150, y + 20 + r() * 150, 6 + r() * 16, 5 + r() * 12, 'rgba(50,44,50,.35)'); continue; }
          const park = (a * 5 + b * 3) % 7 === 0 || (a === 3 && b === 3) || (a === 4 && b === 4);
          if (park) { box(x + 7, y + 7, 178, 178, '#8fb26a', 8); box(x + 88, y + 7, 14, 178, '#d6cba4'); box(x + 7, y + 88, 178, 14, '#d6cba4'); for (let k = 0; k < 16; k++) { const u = x + 20 + r() * 150, v = y + 20 + r() * 150; if (Math.abs(u - x - 95) > 18 && Math.abs(v - y - 95) > 18) tree(u, v, 8 + r() * 6); } continue; }
          // Low buildings around the edge of the block. The tall towers stand in the middle and are drawn by the game.
          for (const [u, v, w, h] of [[8, 8, 40, 34], [54, 8, 34, 30], [102, 8, 38, 32], [146, 8, 38, 38], [8, 150, 38, 34], [54, 154, 40, 30], [102, 152, 34, 32], [146, 146, 38, 38], [8, 52, 26, 40], [8, 100, 26, 40], [158, 56, 26, 38], [158, 102, 26, 36]]) {
            if (r() < .16) { tree(x + u + w / 2, y + v + h / 2, 10); continue; }
            box(x + u + 5, y + v + 8, w, h, 'rgba(20,28,40,.28)', 2); box(x + u, y + v, w, h, ['#c98d6d', '#d8c7a6', '#a9adb3', '#b9756a', '#cfd2d4', '#8d99a6'][r() * 6 | 0], 2); box(x + u, y + v + h - 6, w, 6, 'rgba(0,0,0,.18)', 2);
            if (r() < .5) box(x + u + w * .3, y + v + h * .25, 8, 7, 'rgba(255,255,255,.5)', 1); }
        }
      } else if (name === 'desert_future') {
        box(0, 0, SW, SH, '#d2ad78');
        for (let k = 0; k < 60; k++) blob(r() * SW, r() * SH, 50 + r() * 120, 30 + r() * 70, r() < .5 ? 'rgba(226,196,146,.55)' : 'rgba(184,142,92,.35)', r() * 6);
        [[21, '#b98f5e'], [15, '#e2c795']].forEach(([w, col]) => list.push(c => { c.strokeStyle = col; c.lineWidth = w * 2; c.beginPath(); c.moveTo(720, 1920); c.lineTo(720, 1500); c.bezierCurveTo(560, 1250, 900, 1000, 720, 760); c.lineTo(720, 280); c.stroke(); }));
        dot(720, 1640, 150, 138, '#b98f5e'); dot(720, 1640, 140, 128, '#c9c3b5');
        blob(720, 370, 440, 280, 'rgba(70,52,66,.28)', 2); blob(720, 360, 390, 235, 'rgba(70,52,66,.35)', 4);
        for (let k = 0; k < 95; k++) { const x = r() * SW, y = r() * SH; if (Math.abs(x - 720) < 190 && (y > 1440 || y < 620)) continue; const s = 8 + r() * 26; blob(x + s * .35, y + s * .5, s, s * .8, 'rgba(70,40,30,.28)', k); blob(x, y, s, s * .8, '#a8704a', k); blob(x - s * .15, y - s * .2, s * .68, s * .5, '#c58a5c', k); }
        for (let k = 0; k < 110; k++) { const x = r() * SW, y = r() * SH, d = 3 + r() * 4; dot(x + 2, y + 3, d, d * .8, 'rgba(70,50,30,.3)'); dot(x, y, d, d * .8, '#8d9a5b'); }
      } else if (name === 'moon' || name === 'deep') {
        box(0, 0, SW, SH, name === 'moon' ? '#0b1220' : '#121227');
        for (let k = 0; k < 18; k++) blob(r() * SW, r() * SH, 160 + r() * 260, 90 + r() * 170, (name === 'moon' ? ['rgba(38,62,104,.2)', 'rgba(50,56,92,.2)', 'rgba(28,66,96,.16)'] : ['rgba(96,44,110,.2)', 'rgba(40,92,104,.18)', 'rgba(120,52,84,.15)'])[k % 3], k);
        for (let k = 0; k < 760; k++) { const d = r() < .08 ? 1.9 : .6 + r() * .7; dot(r() * SW, r() * SH, d, d, `rgba(255,255,255,${(.3 + r() * .55).toFixed(2)})`); }
        if (name === 'moon') {
          dot(960, 960, 306, 306, 'rgba(210,220,235,.12)'); dot(960, 960, 290, 290, '#a9abb0'); list.push(c => { c.save(); c.beginPath(); c.arc(960, 960, 290, 0, 7); c.clip(); });
          for (let k = 0; k < 9; k++) blob(760 + r() * 400, 760 + r() * 400, 50 + r() * 80, 40 + r() * 60, 'rgba(120,122,132,.5)', k);
          for (let k = 0; k < 46; k++) { const a = r() * 6.28, d = Math.sqrt(r()) * 280, s = 6 + r() * r() * 34, x = 960 + Math.cos(a) * d, y = 960 + Math.sin(a) * d; dot(x, y, s, s * .94, '#c4c6ca'); dot(x + s * .1, y + s * .12, s * .82, s * .76, '#85878f'); dot(x + s * .18, y + s * .22, s * .6, s * .54, '#999ba2'); }
          list.push(c => { const g = c.createRadialGradient(860, 850, 120, 960, 960, 300); g.addColorStop(0, 'rgba(255,255,255,.16)'); g.addColorStop(.6, 'rgba(0,0,0,0)'); g.addColorStop(1, 'rgba(5,10,25,.5)'); c.fillStyle = g; c.fillRect(660, 660, 600, 600); c.restore(); });
        } else for (let k = 0; k < 16; k++) { const x = r() * SW, y = r() * SH, w = 8 + r() * 22, a = r() * 3; if (Math.hypot(x - 960, y - 960) < 330) continue; list.push(c => { c.save(); c.translate(x, y); c.rotate(a); c.fillStyle = '#2b3344'; c.fillRect(-w, -w * .35, w * 2, w * .7); c.fillStyle = '#3b4559'; c.fillRect(-w, -w * .35, w * 1.4, w * .3); c.restore(); }); }
      } else if (name === 'front') {
        box(0, 0, SW, SH, '#86a35c');
        const cols = ['#93ae63', '#a7b568', '#7d9b56', '#c4b870', '#8aa862', '#b3a866'];
        for (let a = 0; a < 8; a++) for (let b = 0; b < 8; b++) { const x = a * 240 + 7, y = b * 240 + 7, col = cols[r() * 6 | 0], split = r() < .45; box(x, y, 226, split ? 108 : 226, col, 4); if (split) box(x, y + 118, 226, 108, cols[r() * 6 | 0], 4); if (r() < .5) for (let q = 12; q < 220; q += 13) box(x + 6, y + q, 214, 2.4, 'rgba(70,80,30,.2)'); }
        for (let k = 0; k <= 8; k++) for (let q = 0; q < 58; q++) { const j = r() * 6 - 3; if (r() < .62) tree(k * 240 + j, q * 34 + r() * 12, 7 + r() * 6); if (r() < .4) tree(q * 34 + r() * 12, k * 240 + j, 7 + r() * 6); }
        [[17, '#a08a5c'], [12, '#c9b483']].forEach(([w, col]) => list.push(c => { c.strokeStyle = col; c.lineWidth = w * 2; c.beginPath(); c.moveTo(0, 1010); c.bezierCurveTo(500, 900, 800, 1160, 960, 1000); c.bezierCurveTo(1180, 800, 1500, 1120, 1920, 930); c.stroke(); }));
        [[400, 560], [1520, 620], [520, 1420], [1300, 1400]].forEach(([x, y], n) => { blob(x, y - 20, 176, 150, '#94814f', n); blob(x, y - 20, 150, 126, '#a8925c', n + 2); for (let k = 0; k < 13; k++) { const a = r() * 6.28, d = 70 + r() * 70, s = 7 + r() * 15; dot(x + Math.cos(a) * d, y - 20 + Math.sin(a) * d * .8, s, s * .85, '#6f5d38'); dot(x + Math.cos(a) * d + 1, y - 18 + Math.sin(a) * d * .8, s * .7, s * .55, '#54462a'); }
          list.push(c => { c.lineJoin = 'round'; for (const [w, col] of [[26, '#6f5d38'], [16, '#443822']]) { c.strokeStyle = col; c.lineWidth = w; c.beginPath(); for (let q = 0; q <= 8; q++) c.lineTo(x - 88 + q * 22, y + 24 + (q % 2 ? 11 : -3)); c.stroke(); } }); });
      } else if (name === 'orbit') {
        box(0, 0, SW, SH, '#0c1626');
        for (let k = 0; k < 16; k++) blob(r() * SW, r() * SH * .8, 160 + r() * 240, 90 + r() * 150, ['rgba(38,62,104,.22)', 'rgba(62,48,104,.2)', 'rgba(28,78,96,.18)'][k % 3], k);
        for (let k = 0; k < 720; k++) { const d = r() < .08 ? 1.9 : .6 + r() * .7; dot(r() * SW, r() * SH, d, d, `rgba(255,255,255,${(.3 + r() * .55).toFixed(2)})`); }
        // Earth fills the bottom of the map
        const ex = 1050, ey = 3230, er = 1700; [[70, .08], [44, .12], [22, .2]].forEach(([w, a]) => dot(ex, ey, er + w, er + w, `rgba(110,190,255,${a})`)); dot(ex, ey, er, er, '#1f5f92');
        list.push(c => { c.save(); c.beginPath(); c.arc(ex, ey, er, 0, 7); c.clip(); });
        for (let k = 0; k < 13; k++) { const a = -2.5 + r() * 1.9, d = er * (.72 + r() * .25), x = ex + Math.cos(a) * d, y = ey + Math.sin(a) * d, w = 70 + r() * 150; blob(x, y, w, w * .6, k % 3 ? '#4d7d4e' : '#a08c5a', k); blob(x + 14, y - 8, w * .6, w * .34, k % 3 ? '#628f57' : '#b7a26d', k + 3); }
        for (let k = 0; k < 60; k++) { const a = -2.6 + r() * 2.1, d = er * (.7 + r() * .29); blob(ex + Math.cos(a) * d, ey + Math.sin(a) * d, 50 + r() * 130, 9 + r() * 20, 'rgba(255,255,255,.42)', k); }
        list.push(c => { c.lineWidth = 60; c.strokeStyle = 'rgba(140,210,255,.2)'; c.beginPath(); c.arc(ex, ey, er - 24, 0, 7); c.stroke(); c.restore(); });
        // The training station, where the ships wait at the end
        const sx = 960, sy = 960; [-1, 1].forEach(q => { box(sx + q * 250 - 58, sy - 62, 116, 124, '#0a111c', 4); for (let u = 0; u < 4; u++) for (let v = 0; v < 4; v++) box(sx + q * 250 - 54 + u * 28, sy - 58 + v * 30, 24, 26, '#28527f', 2); box(sx + q * 188 - 22, sy - 7, 44, 14, '#8a949c', 3); });
        box(sx - 186, sy - 66, 372, 132, '#0a111c', 30); box(sx - 182, sy - 62, 364, 124, '#5d6873', 27); box(sx - 172, sy - 52, 344, 104, '#46515c', 20);
      } else {
        box(0, 0, SW, SH, '#dfe9ef');
        for (let k = 0; k < 70; k++) blob(r() * SW, r() * SH, 60 + r() * 130, 30 + r() * 80, r() < .5 ? 'rgba(255,255,255,.7)' : 'rgba(190,210,224,.55)', r() * 6);
        for (let k = 0; k < 15; k++) { const x = r() * SW, y = r() * SH, w = 40 + r() * 90; blob(x, y, w * 1.1, w * .6, '#f7fbfd', k); blob(x, y, w, w * .52, '#8cc0d6', k); blob(x, y + 4, w * .9, w * .44, '#63a5c2', k); }
        for (let k = 0; k < 46; k++) list.push((x0 => { const pts = [[r() * SW, r() * SH]]; let a = r() * 6; for (let q = 0; q < 7; q++) { a += (r() - .5) * 1.1; const [x, y] = pts[pts.length - 1]; pts.push([x + Math.cos(a) * 46, y + Math.sin(a) * 46]); } return c => { c.strokeStyle = 'rgba(110,160,185,.6)'; c.lineWidth = 2.6; c.lineJoin = 'round'; c.beginPath(); pts.forEach(p => c.lineTo(...p)); c.stroke(); }; })());
        for (let k = 0; k < 60; k++) { const x = r() * SW, y = r() * SH, s = 9 + r() * 22; blob(x + s * .4, y + s * .6, s, s * .8, 'rgba(60,90,115,.28)', k); blob(x, y, s, s * .8, '#aebfcb', k); blob(x - s * .15, y - s * .22, s * .72, s * .55, '#f4f9fc', k); }
      }
    }
    c.scale(K, K); c.translate(-(i % across) * T, -(i / across | 0) * T); drawn[name].forEach(d => d(c));
    return cv;
  }
  return { sprites, tile, chart, map, MAPS, MARKED: ['player', 'wingman', 'dh4', 'bomber', 'p40', 'p400', 'b26', 'b17', 'p51', 'p47', 'p38', 'bf109', 'fw190', 'me110', 'zero', 'val', 'kate', 'c54', 'c119', 't6', 'yak', 'f86', 'mig15', 'f84', 'u2', 'rf101', 'f104', 'sr71', 'f105', 'f4', 'mig21', 'c130', 'b52', 'ac130', 'f15', 'f15e', 'tornado', 'mig29', 'a10', 'f16', 'kc135', 'f22', 'f35', 'cv22', 'scout', 'twoseater', 'ace', 'balloon'], LANDS };
})();

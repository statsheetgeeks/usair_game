// The logo and the sky on the title page. render.mjs loads this after the fonts.
const FRONT = (() => {
  const NAVY = '#0f2740', RED = '#c8322b', BLUE = '#1f4f9c', WHITE = '#fffdf7', TAU = Math.PI * 2;
  const canvas = (w, h) => { const cv = document.createElement('canvas'); cv.width = w; cv.height = h; return [cv, cv.getContext('2d')]; };
  const path = (c, pts) => { c.beginPath(); pts.forEach(([x, y], i) => i ? c.lineTo(x, y) : c.moveTo(x, y)); c.closePath(); };

  // US AIR, where the A is the top point of a star. Stripes run out from the sides of the star, below the words.
  function logo() {
    const W = 1200, H = 750, R = 372, cx = W / 2, cy = 408, [cv, c] = canvas(W, H);
    const at = (r, i) => [cx + r * Math.sin(i * Math.PI / 5), cy - r * Math.cos(i * Math.PI / 5)];
    const inner = R * .382, star = [...Array(10)].map((_, i) => at(i % 2 ? inner : R, i));
    const line = cy - R * Math.cos(TAU / 5);   // the top edge of the star's arms, where the words stand
    c.lineJoin = 'round';

    // Stripes: red and blue in turn, shorter further down, with slanted ends
    const n = 5, top = line + 22, tall = 34, gap = 9;
    const bars = [];
    for (let i = 0; i < n; i++) for (const s of [-1, 1]) {
      const y = top + i * (tall + gap), out = 560 - i * 52;
      bars.push([i % 2 ? RED : BLUE, [[cx, y], [cx + s * out, y], [cx + s * (out - 38), y + tall], [cx, y + tall]]]);
    }
    c.strokeStyle = NAVY; c.lineWidth = 26;
    for (const [, p] of bars) { path(c, p); c.stroke(); }
    c.strokeStyle = WHITE; c.lineWidth = 12;
    for (const [, p] of bars) { path(c, p); c.stroke(); }
    for (const [col, p] of bars) { c.fillStyle = col; path(c, p); c.fill(); }

    // US and IR stand close to the A and lower than it, so that it belongs to both: USA and AIR
    c.font = '200px Slab'; c.textBaseline = 'alphabetic';
    const cap = c.measureText('U').actualBoundingBoxAscent, want = 178, k = want / cap;
    const word = (text, x, right) => {
      const w = c.measureText(text).width * k * .98;
      c.save(); c.translate(right ? x - w : x, line - 6); c.scale(k * .98, k);
      c.strokeStyle = NAVY; c.lineWidth = 30 / k; c.strokeText(text, 0, 0);
      c.fillStyle = WHITE; c.fillText(text, 0, 0);
      c.restore();
    };
    word('US', cx - 94, true); word('IR', cx + 94, false);

    // The star, with a white edge, a shaded side on each point, and the A cut out of its top
    path(c, star); c.strokeStyle = NAVY; c.lineWidth = 44; c.stroke();
    path(c, star); c.strokeStyle = WHITE; c.lineWidth = 20; c.stroke();
    path(c, star); c.fillStyle = RED; c.fill();
    c.save(); path(c, star); c.clip();
    for (let i = 0; i < 10; i += 2) { path(c, [[cx, cy], at(R, i), at(inner, i + 1)]); c.fillStyle = '#a3231d'; c.fill(); }
    c.restore();
    // The A: two legs down the edges of the top point, and a bar between them
    const tip = cy - R, half = y => (y - tip) * Math.tan(Math.PI / 10), leg = 46, hole = tip + leg / Math.tan(Math.PI / 10) * .96, bar = line - 82, foot = line - 40;
    const inside = y => Math.max(0, half(y) - leg * .96);
    path(c, [[cx, tip], [cx + half(line), line], [cx - half(line), line]]); c.fillStyle = c.strokeStyle = WHITE; c.lineWidth = 5; c.fill(); c.stroke();
    c.fillStyle = '#8f1d18';
    path(c, [[cx, hole - 26], [cx + inside(bar) + 7, bar], [cx - inside(bar) - 7, bar]]); c.fill();
    path(c, [[cx - inside(foot) - 3, foot], [cx + inside(foot) + 3, foot], [cx + inside(line) + 5, line + 2], [cx - inside(line) - 5, line + 2]]); c.fill();
    return cv;
  }

  function sky() {
    const W = 1080, H = 2100, [cv, c] = canvas(W, H);
    const g = c.createLinearGradient(0, 0, 0, H);
    for (const [t, col] of [[0, '#2b6ca8'], [.35, '#5aa2d0'], [.62, '#a9d6e6'], [.8, '#f3dfb4'], [1, '#e9b27a']]) g.addColorStop(t, col);
    c.fillStyle = g; c.fillRect(0, 0, W, H);
    c.save(); c.translate(W * .5, H * .24);   // rays from behind the logo
    for (let i = 0; i < 18; i++) { const a = i / 18 * TAU; path(c, [[0, 0], [Math.cos(a) * 2600, Math.sin(a) * 2600], [Math.cos(a + .17) * 2600, Math.sin(a + .17) * 2600]]); c.fillStyle = 'rgba(255,255,255,.075)'; c.fill(); }
    c.restore();
    return cv;
  }

  // One cartoon cloud with a flat, shaded bottom
  function cloud(seed) {
    const W = 900, H = 330, [cv, c] = canvas(W, H);
    let s = seed; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    const puffs = [...Array(9)].map((_, i) => { const t = (i + .5) / 9; return [80 + t * (W - 160), 215 - Math.sin(t * Math.PI) * (50 + rnd() * 60), 48 + Math.sin(t * Math.PI) * (45 + rnd() * 28)]; });
    const all = dy => { c.beginPath(); for (const [x, y, r] of puffs) { c.moveTo(x + r, y + dy); c.arc(x, y + dy, r, 0, TAU); } c.roundRect(40, 172 + dy, W - 80, 90, 45); c.fill(); };
    c.save(); c.beginPath(); c.roundRect(30, -200, W - 60, 462, 46); c.clip();
    c.fillStyle = '#b9d6e6'; all(0); c.globalCompositeOperation = 'source-atop'; c.fillStyle = '#ffffff'; all(-34);
    c.restore();
    return cv;
  }
  return { logo, sky, cloud };
})();

// Draws every picture and sound used by the game. Run from this folder: node render.mjs
// Needs Node.js and Playwright (npm install playwright). You only need this to change the art, not to play or build.
import { createRequire } from 'node:module';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
const { chromium } = createRequire(import.meta.url)('playwright');
const here = dirname(fileURLToPath(import.meta.url)), root = join(here, '../..');
const put = (file, url) => { const f = join(root, file); mkdirSync(dirname(f), { recursive: true }); writeFileSync(f, Buffer.from(url.split(',').pop(), 'base64')); };

const browser = await chromium.launch(), page = await browser.newPage();
await page.addScriptTag({ path: join(here, 'art.js') });
await page.addScriptTag({ path: join(here, 'audio.js') });
await page.addScriptTag({ path: join(here, 'front.js') });

const pics = await page.evaluate(() => {
  const out = {}, base = ART.sprites('base'), snake = s => s.replace(/[A-Z]/g, c => '_' + c.toLowerCase());
  for (const [k, s] of Object.entries(base)) {
    out[`art/sprites/${snake(k)}.png`] = s.cv.toDataURL();
    if (!/Gun|dot|bullet|soldier|wreck|crate|repair|cloud|player|wingman|dh4|p40|b26|strip|torpedo|clearing|parcel|chute|runway|dropzone|section|child|candy|c54|c119|t6|yak|f86|f84|u2|rf101|f104|sr71|radar|sam|pad|airbase|site|storm|f105|f4|c130|huey|shrike|bigbomb|landing|chaff|f117|f16|a10|b2|kc135|airfield|homes|f22|f35|drone|rider|falcata|station|giant|dart|bulwark|shepherd|mate|rock|meridian|pod|moonbase|hauler|mothership|frigate/.test(k)) out[`art/flash/${snake(k)}.png`] = s.white.toDataURL();
  }
  for (const set of ['generic', 'historic']) { const m = ART.sprites(set); for (const k of ART.MARKED) out[`art/markings/${set}/${k}.png`] = m[k].cv.toDataURL(); }
  for (const [land, { last }] of Object.entries(ART.LANDS)) for (let i = 0; i <= last + 1; i++) out[`art/ground/${land}/${String(i).padStart(2, '0')}.webp`] = ART.tile(land, i).toDataURL('image/webp', .92);
  for (let i = 0; i < 16; i++) out[`art/ground/islands/${String(i).padStart(2, '0')}.webp`] = ART.chart(i).toDataURL('image/webp', .92);
  for (const [name, { count }] of Object.entries(ART.MAPS)) for (let i = 0; i < count; i++) out[`art/ground/${name}/${String(i).padStart(2, '0')}.webp`] = ART.map(name, i).toDataURL('image/webp', .92);
  // App icon: the player's plane over sky blue, inside the area Android never crops
  const marks = ART.sprites('generic').player.cv, icon = (size, plane, bg) => {
    const cv = document.createElement('canvas'); cv.width = cv.height = size; const c = cv.getContext('2d');
    if (bg) { const g = c.createLinearGradient(0, 0, 0, size); g.addColorStop(0, '#7db8d6'); g.addColorStop(1, '#2c6791'); c.fillStyle = g; c.fillRect(0, 0, size, size); }
    if (plane) { c.imageSmoothingQuality = 'high'; const w = size * plane, h = w * 60 / 66; for (const p of [base.player.cv, marks]) c.drawImage(p, (size - w) / 2, (size - h) / 2, w, h); }
    return cv.toDataURL();
  };
  out['art/icon/icon.png'] = icon(512, .84, true); out['art/icon/launcher.png'] = icon(192, .84, true);
  out['art/icon/foreground.png'] = icon(432, .56, false); out['art/icon/background.png'] = icon(432, 0, true);
  const mono = document.createElement('canvas'); mono.width = mono.height = 432;   // one-color icon for Android's themed icons
  mono.getContext('2d').drawImage(base.player.white, 95, 106, 242, 220); out['art/icon/monochrome.png'] = mono.toDataURL();
  return out;
});
// The title page. Its two planes are 3D models, which hero.gd draws.
Object.assign(pics, await page.evaluate(async font => {
  document.fonts.add(await new FontFace('Slab', `url(data:font/ttf;base64,${font})`).load());
  return { 'art/front/logo.png': FRONT.logo().toDataURL(), 'art/front/cloud.png': FRONT.cloud(7).toDataURL(), 'art/front/sky.webp': FRONT.sky().toDataURL('image/webp', .92) };
}, readFileSync(join(root, 'fonts/AlfaSlabOne-Regular.ttf')).toString('base64')));
for (const [f, url] of Object.entries(pics)) put(f, url);
for (const n of await page.evaluate(() => SND.names)) { const { data, peak } = await page.evaluate(n => SND.render(n), n); put(`audio/${n}.wav`, data); console.log(n, 'peak', peak.toFixed(2)); }
await browser.close();
console.log(Object.keys(pics).length, 'pictures');

// Source sounds for US Air. render.mjs turns these into the WAV files in /audio.
const SND = (() => {
  const RATE = 44100;
  let ac, out, noise;
  const mel = [67, 0, 67, 69, 71, 0, 67, 0, 74, 0, 71, 0, 67, 0, 0, 0, 72, 0, 72, 71, 69, 0, 72, 0, 71, 0, 69, 0, 66, 0, 62, 0, 67, 0, 67, 69, 71, 0, 74, 0, 76, 0, 74, 71, 72, 0, 69, 0, 71, 0, 67, 0, 69, 0, 66, 0, 67, 0, 62, 0, 67, 0, 0, 0];
  const bas = [43, 50, 43, 50, 43, 50, 43, 47, 48, 43, 48, 43, 50, 45, 50, 42, 43, 50, 43, 50, 48, 43, 45, 50, 43, 40, 45, 50, 43, 50, 43, 43];
  const hz = m => 440 * 2 ** ((m - 69) / 12);
  function tone(f, t, len, vol, type, to, slide) { const o = ac.createOscillator(), g = ac.createGain(); o.type = type; o.frequency.setValueAtTime(f, t); if (slide) o.frequency.exponentialRampToValueAtTime(slide, t + len); g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(.001, t + len); o.connect(g).connect(to); o.start(t); o.stop(t + len); }
  function hiss(t, len, vol, freq, to, type = 'lowpass') { const s = ac.createBufferSource(), f = ac.createBiquadFilter(), g = ac.createGain(); s.buffer = noise; f.type = type; f.frequency.value = freq; g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(.001, t + len); s.connect(f).connect(g).connect(to); s.start(t, Math.random() * .4, len); }

  function engine() {
    const e = ac.createOscillator(), l = ac.createBiquadFilter(), g = ac.createGain(), v = ac.createOscillator(), vg = ac.createGain();
    e.type = 'sawtooth'; e.frequency.value = 58; l.frequency.value = 240; g.gain.value = .07; v.frequency.value = 17; vg.gain.value = .03;
    v.connect(vg).connect(g.gain); e.connect(l).connect(g).connect(out); e.start(); v.start();
  }
  function march() {
    const music = ac.createGain(); music.gain.value = .5; music.connect(out);
    for (let step = 0; step < 128; step++) {
      const next = step * .125, n = mel[step % 64];
      if (n) { tone(hz(n), next, .24, .11, 'square', music); tone(hz(n + 12), next, .16, .03, 'triangle', music); }
      if (step % 2 === 0) tone(hz(bas[(step >> 1) % 32]), next, .2, .3, 'triangle', music);
      if ([0, 3, 4, 6, 7].includes(step % 8)) hiss(next, .07, step % 8 === 4 ? .2 : .09, 1800, music, 'highpass');
    }
  }
  // [seconds to render, seconds to skip at the start, how to make it]. Loops skip ahead so that they join up.
  const SOUNDS = {
    engine: [2, 1, engine],
    march: [16, 8, march],
    gun: [.06, 0, () => hiss(0, .05, .13, 1500, out, 'bandpass')],
    hit: [.05, 0, () => tone(900, 0, .04, .06, 'square', out, 400)],
    boom: [.45, 0, () => { hiss(0, .4, .55, 900, out); tone(160, 0, .25, .5, 'sine', out, 35); }],
    bigboom: [1.15, 0, () => { hiss(0, 1.1, 1, 500, out); tone(110, 0, .7, .5, 'sine', out, 35); }],
    hurt: [.4, 0, () => { hiss(0, .3, .7, 2500, out); tone(320, 0, .35, .3, 'sawtooth', out, 70); }],
    good: [.45, 0, () => [67, 71, 74, 79].forEach((n, i) => tone(hz(n + 5), i * .07, .2, .16, 'triangle', out))],
    order: [.3, 0, () => { tone(620, 0, .12, .16, 'triangle', out); tone(930, .09, .18, .16, 'triangle', out); }],
    drop: [.5, 0, () => tone(900, 0, .45, .12, 'sine', out, 300)],
    warn: [1.05, 0, () => tone(1500, 0, 1, .05, 'sine', out, 500)]
  };
  async function render(name) {
    const [secs, skip, make] = SOUNDS[name];
    ac = new OfflineAudioContext(1, Math.round(secs * RATE), RATE); out = ac.destination;
    noise = ac.createBuffer(1, RATE, RATE); const d = noise.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    make();
    const s = (await ac.startRendering()).getChannelData(0).subarray(skip * RATE), b = new DataView(new ArrayBuffer(44 + s.length * 2));
    const str = (o, t) => [...t].forEach((c, i) => b.setUint8(o + i, c.charCodeAt(0)));
    str(0, 'RIFF'); b.setUint32(4, 36 + s.length * 2, true); str(8, 'WAVEfmt '); b.setUint32(16, 16, true); b.setUint16(20, 1, true); b.setUint16(22, 1, true);
    b.setUint32(24, RATE, true); b.setUint32(28, RATE * 2, true); b.setUint16(32, 2, true); b.setUint16(34, 16, true); str(36, 'data'); b.setUint32(40, s.length * 2, true);
    let peak = 0; s.forEach((v, i) => { peak = Math.max(peak, Math.abs(v)); b.setInt16(44 + i * 2, Math.max(-1, Math.min(1, v)) * 32767, true); });
    let bin = ''; new Uint8Array(b.buffer).forEach(v => bin += String.fromCharCode(v));
    return { data: btoa(bin), peak };
  }
  return { render, names: Object.keys(SOUNDS) };
})();

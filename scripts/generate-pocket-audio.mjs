// La Roma Pocket's effects and music: project-original procedural synthesis, no samples,
// no recordings, no third-party models. Deterministic: the same script writes the same bytes.
//
//   node scripts/generate-pocket-audio.mjs          writes game/assets/audio/pocket/
//
// Effects are short 16-bit mono WAVs. Music loops are rendered to WAV and encoded to MP3
// with the local ffmpeg (libmp3lame), which Godot plays and loops on the Web.
// Voices come from scripts/voice-pocket.py and share the rights file written here.
import fs from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';

const RATE = 22050;
const root = path.resolve(import.meta.dirname, '..');
const outDir = path.join(root, 'game/assets/audio/pocket');
const source = 'scripts/generate-pocket-audio.mjs';
const rights = 'Project-original procedural synthesis; no external samples, recordings or models.';

// ---- a tiny deterministic synth -------------------------------------------------------
let seed = 0x5eed;
const noise = () => {
  seed = (Math.imul(1664525, seed) + 1013904223) >>> 0;
  return (seed / 0xffffffff) * 2 - 1;
};
const waves = {
  sine: (p) => Math.sin(2 * Math.PI * p),
  square: (p) => (p % 1 < 0.5 ? 0.6 : -0.6),
  triangle: (p) => 1 - 4 * Math.abs((p % 1) - 0.5),
  saw: (p) => 2 * (p % 1) - 1,
};
const midi = (n) => 440 * Math.pow(2, (n - 69) / 12);

// A voice: wave, frequency sweep from f0 to f1, attack and exponential-ish decay.
function tone(buf, at, len, { wave = 'sine', f0, f1 = f0, gain = 0.5, attack = 0.005, curve = 2, vibrato = 0 }) {
  const start = Math.floor(at * RATE);
  const count = Math.floor(len * RATE);
  let phase = 0;
  for (let i = 0; i < count && start + i < buf.length; i++) {
    const t = i / count;
    const f = f0 + (f1 - f0) * t + (vibrato ? Math.sin(i / RATE * 2 * Math.PI * 6) * vibrato : 0);
    phase += f / RATE;
    const env = Math.min(1, i / RATE / attack) * Math.pow(1 - t, curve);
    buf[start + i] += waves[wave](phase) * env * gain;
  }
}

// Filtered noise: `tone` low-pass smoothing (0..1, lower is darker), shaped by an envelope.
function hiss(buf, at, len, { gain = 0.4, smooth = 0.3, attack = 0.002, curve = 3, pulse = 0 }) {
  const start = Math.floor(at * RATE);
  const count = Math.floor(len * RATE);
  let last = 0;
  for (let i = 0; i < count && start + i < buf.length; i++) {
    const t = i / count;
    last += (noise() - last) * smooth;
    const gate = pulse ? (Math.sin(i / RATE * 2 * Math.PI * pulse) > 0 ? 1 : 0.25) : 1;
    buf[start + i] += last * Math.min(1, i / RATE / attack) * Math.pow(1 - t, curve) * gain * gate;
  }
}

function kick(buf, at, gain = 0.7) { tone(buf, at, 0.18, { f0: 140, f1: 45, gain, curve: 3 }); }
function snap(buf, at, gain = 0.3) { hiss(buf, at, 0.12, { gain, smooth: 0.6, curve: 4 }); }
function hat(buf, at, gain = 0.12) { hiss(buf, at, 0.04, { gain, smooth: 0.95, curve: 5 }); }
function guiro(buf, at, len, gain = 0.14) { hiss(buf, at, len, { gain, smooth: 0.8, curve: 1, pulse: 38 }); }
function marimba(buf, at, n, gain = 0.32, len = 0.45) {
  tone(buf, at, len, { f0: midi(n), gain, curve: 4 });
  tone(buf, at, len * 0.4, { f0: midi(n) * 4, gain: gain * 0.25, curve: 6 });
}

const seconds = (s) => new Float32Array(Math.ceil(s * RATE));

function pcm16(buf, peak = 0.89) {
  let max = 0;
  for (const v of buf) max = Math.max(max, Math.abs(v));
  const scale = max > 0 ? (peak * 32767) / max : 0;
  const data = Buffer.alloc(buf.length * 2);
  for (let i = 0; i < buf.length; i++) data.writeInt16LE(Math.round(buf[i] * scale), i * 2);
  const wav = Buffer.alloc(44 + data.length);
  wav.write('RIFF', 0); wav.writeUInt32LE(wav.length - 8, 4); wav.write('WAVEfmt ', 8);
  wav.writeUInt32LE(16, 16); wav.writeUInt16LE(1, 20); wav.writeUInt16LE(1, 22);
  wav.writeUInt32LE(RATE, 24); wav.writeUInt32LE(RATE * 2, 28); wav.writeUInt16LE(2, 32);
  wav.writeUInt16LE(16, 34); wav.write('data', 36); wav.writeUInt32LE(data.length, 40);
  data.copy(wav, 44);
  return wav;
}

// ---- effects --------------------------------------------------------------------------
const effects = {
  // A coin and a pluck: someone takes the corner.
  hire(b) { tone(b, 0, 0.12, { wave: 'square', f0: midi(76), gain: 0.25 }); tone(b, 0.07, 0.2, { wave: 'triangle', f0: midi(83), gain: 0.4 }); },
  // Three rising notes, brighter each time.
  upgrade(b) { [72, 76, 79, 84].forEach((n, i) => tone(b, i * 0.06, 0.2, { wave: 'square', f0: midi(n), gain: 0.22 })); },
  // ★★★: a whoosh of fire under a fanfare.
  upgrade3(b) { hiss(b, 0, 0.5, { gain: 0.35, smooth: 0.15, attack: 0.15, curve: 1.5 }); [72, 76, 79, 84, 88].forEach((n, i) => tone(b, 0.05 + i * 0.05, 0.3, { wave: 'square', f0: midi(n), gain: 0.2 })); },
  // A short thump.
  hit(b) { tone(b, 0, 0.09, { f0: 220, f1: 90, gain: 0.6, curve: 3 }); hiss(b, 0, 0.05, { gain: 0.25, smooth: 0.5 }); },
  // Someone got in: a door slam and a knock.
  leak(b) { tone(b, 0, 0.22, { f0: 110, f1: 55, gain: 0.8, curve: 2 }); hiss(b, 0, 0.12, { gain: 0.5, smooth: 0.2 }); tone(b, 0.2, 0.06, { f0: 400, f1: 300, gain: 0.3 }); tone(b, 0.29, 0.06, { f0: 400, f1: 300, gain: 0.3 }); },
  // A coin.
  coin(b) { tone(b, 0, 0.06, { wave: 'square', f0: midi(88), gain: 0.18 }); tone(b, 0.05, 0.14, { wave: 'square', f0: midi(93), gain: 0.18 }); },
  // A card flips onto the table.
  card(b) { hiss(b, 0, 0.16, { gain: 0.4, smooth: 0.7, attack: 0.03, curve: 2 }); tone(b, 0.1, 0.08, { f0: 900, f1: 600, gain: 0.15 }); },
  // Three join into one: a pop and a chime.
  merge(b) { tone(b, 0, 0.08, { f0: 300, f1: 900, gain: 0.5 }); [84, 88, 91].forEach((n, i) => marimba(b, 0.08 + i * 0.07, n, 0.35, 0.35)); },
  // A boss arrives: a low horn with a wobble.
  boss(b) { tone(b, 0, 0.6, { wave: 'saw', f0: midi(40), gain: 0.35, attack: 0.04, curve: 1.2, vibrato: 3 }); tone(b, 0, 0.6, { wave: 'saw', f0: midi(47), gain: 0.25, attack: 0.04, curve: 1.2, vibrato: 3 }); },
  // A tip: a soft ding.
  tip(b) { marimba(b, 0, 88, 0.4, 0.4); },
  // Here they come: a street whistle.
  wave(b) { tone(b, 0, 0.14, { f0: 2400, f1: 2600, gain: 0.25, vibrato: 60 }); tone(b, 0.18, 0.24, { f0: 2400, f1: 2000, gain: 0.25, vibrato: 60 }); },
  // Hora Pico's surprises. The gas truck: an original little tune on a cheap PA horn.
  actor_gas(b) { [67, 72, 76, 79, 76, 72].forEach((n, i) => tone(b, i * 0.15, 0.14, { wave: 'square', f0: midi(n), gain: 0.2, vibrato: 4 })); tone(b, 0.9, 0.3, { wave: 'square', f0: midi(84), gain: 0.18, vibrato: 6 }); hiss(b, 0, 1.2, { gain: 0.05, smooth: 0.5, curve: 0.5 }); },
  // The tamalero: a bike bell twice and a crackle from his speaker.
  actor_tamalero(b) { [0, 0.18].forEach((at) => { tone(b, at, 0.25, { f0: 2900, gain: 0.22, curve: 3 }); tone(b, at, 0.25, { f0: 3480, gain: 0.12, curve: 3 }); }); hiss(b, 0.4, 0.3, { gain: 0.18, smooth: 0.2, pulse: 22 }); },
  // Firulais: two barks.
  actor_perro(b) { [0, 0.24].forEach((at) => { tone(b, at, 0.13, { wave: 'saw', f0: 620, f1: 330, gain: 0.35, curve: 2 }); hiss(b, at, 0.1, { gain: 0.3, smooth: 0.35, curve: 3 }); }); },
  // The pesero: a two-tone horn and the brakes.
  actor_pesero(b) { [[0, 349], [0, 440], [0.28, 349], [0.28, 440]].forEach(([at, f]) => tone(b, at, 0.22, { wave: 'saw', f0: f, gain: 0.18, attack: 0.01, curve: 1 })); hiss(b, 0.55, 0.3, { gain: 0.25, smooth: 0.92, attack: 0.02, curve: 1.5 }); },
  // A fight or a wave won.
  win(b) { [72, 76, 79].forEach((n, i) => marimba(b, i * 0.09, n, 0.4, 0.4)); marimba(b, 0.3, 84, 0.5, 0.6); },
};
const lengths = { actor_gas: 1.25, actor_tamalero: 0.75, actor_perro: 0.42, actor_pesero: 0.9, upgrade3: 0.55, leak: 0.36, boss: 0.62, merge: 0.5, win: 0.9, wave: 0.44, tip: 0.42 };

// ---- music loops ----------------------------------------------------------------------
// Each loop is 8 bars; the patterns are written out so the result is the same every time.
function song({ bpm, bars = 8, chords, steps }) {
  const beat = 60 / bpm;
  const buf = seconds(bars * 4 * beat + 0.6);
  for (let bar = 0; bar < bars; bar++) {
    const chord = chords[bar % chords.length];
    for (let step = 0; step < 16; step++) {
      const at = (bar * 16 + step) * beat / 4;
      steps(buf, at, bar, step, chord, beat);
    }
  }
  // Fold the tail into the start so the loop is seamless.
  const loop = Math.floor(bars * 4 * beat * RATE);
  const out = new Float32Array(loop);
  for (let i = 0; i < buf.length; i++) out[i % loop] += buf[i];
  // Gentle saturation so the drums don't set the level for everything else.
  let max = 0;
  for (const v of out) max = Math.max(max, Math.abs(v));
  for (let i = 0; i < out.length; i++) out[i] = Math.tanh((out[i] / max) * 2.6);
  return out;
}

const music = {
  // Pleito: a cumbia shuffle. Bass on 1 and 3 (root, fifth), güiro long-short-short, marimba hook.
  pleito: () => song({
    bpm: 96,
    chords: [[57, 60, 64], [62, 65, 69], [64, 68, 71], [57, 60, 64], [62, 65, 69], [57, 60, 64], [64, 68, 71], [57, 60, 64]],
    steps(b, at, bar, step, chord, beat) {
      if (step % 8 === 0) tone(b, at, beat * 0.9, { wave: 'triangle', f0: midi(chord[0] - 24 + (step === 8 ? 7 : 0)), gain: 0.5, curve: 1.5 });
      if (step % 4 === 0) kick(b, at, 0.45);
      if (step % 4 === 2) snap(b, at, 0.18);
      if (step % 4 === 0) guiro(b, at, beat * 0.45);
      if (step % 4 === 2 || step % 4 === 3) guiro(b, at, beat * 0.18);
      const hook = [0, null, 2, 1, null, 2, 0, null, 1, null, 2, null, 1, 0, null, null];
      if (hook[step] !== null && bar % 2 === 0) marimba(b, at, chord[hook[step]] + 12, 0.28);
      if (bar % 2 === 1 && step % 4 === 0) marimba(b, at, chord[(step / 4) % 3] + 12, 0.2, 0.3);
    },
  }),
  // Hora Pico: a tense street groove. Four on the floor, a square ostinato, a car horn now and then.
  hora_pico: () => song({
    bpm: 118,
    chords: [[50, 53, 57], [50, 53, 57], [46, 50, 53], [48, 52, 55], [50, 53, 57], [50, 53, 57], [46, 50, 53], [45, 49, 52]],
    steps(b, at, bar, step, chord, beat) {
      if (step % 4 === 0) kick(b, at, 0.55);
      if (step % 2 === 1) hat(b, at, 0.1);
      if (step % 8 === 4) snap(b, at, 0.22);
      if (step % 2 === 0) tone(b, at, beat * 0.45, { wave: 'triangle', f0: midi(chord[0] - 12), gain: 0.4, curve: 2 });
      const run = [0, 1, 2, 1];
      if (step % 2 === 0) tone(b, at, beat * 0.3, { wave: 'square', f0: midi(chord[run[(step / 2) % 4]] + 12), gain: 0.09, curve: 3 });
      if (bar === 3 && step === 12) { tone(b, at, 0.25, { wave: 'saw', f0: 415, gain: 0.08 }); tone(b, at, 0.25, { wave: 'saw', f0: 523, gain: 0.08 }); }
    },
  }),
  // 30 Turnos: a calm marimba walk, soft bass, no drums.
  turnos: () => song({
    bpm: 84,
    chords: [[60, 64, 67], [57, 60, 64], [65, 69, 72], [67, 71, 74], [60, 64, 67], [57, 60, 64], [62, 65, 69], [67, 71, 74]],
    steps(b, at, bar, step, chord, beat) {
      if (step === 0 || step === 8) tone(b, at, beat * 1.8, { f0: midi(chord[0] - 24), gain: 0.35, curve: 1.2 });
      const arp = [0, 1, 2, 1];
      if (step % 2 === 0) marimba(b, at, chord[arp[(step / 2) % 4]] + (step >= 8 ? 12 : 0), 0.22, 0.6);
      if (step === 14 && bar % 2 === 1) marimba(b, at, chord[2] + 12, 0.18, 0.5);
    },
  }),
  // La Mudanza: a bouncy moving-day cumbia. Güiro, a marimba bassline on the off-beat, a light hook.
  mudanza: () => song({
    bpm: 96,
    chords: [[55, 59, 62], [55, 59, 62], [60, 64, 67], [62, 66, 69], [55, 59, 62], [52, 55, 59], [60, 64, 67], [62, 66, 69]],
    steps(b, at, bar, step, chord, beat) {
      if (step % 4 === 0) tone(b, at, beat * 0.5, { wave: 'triangle', f0: midi(chord[0] - 12), gain: 0.38, curve: 2 });
      if (step % 4 === 2) tone(b, at, beat * 0.35, { wave: 'triangle', f0: midi(chord[2] - 24), gain: 0.3, curve: 2 });
      if (step % 4 === 0) guiro(b, at, beat * 0.4, 0.1);
      if (step % 4 === 2) hat(b, at, 0.09);
      if (step % 4 === 3) marimba(b, at, chord[1] + 12, 0.16, 0.25);
      const hook = [2, null, 1, null, 0, null, 1, 2, null, 2, null, 1, 0, null, null, null];
      if (bar % 2 === 0 && hook[step] !== null) marimba(b, at, chord[hook[step]] + 24, 0.2, 0.35);
    },
  }),
};

// ---- write ----------------------------------------------------------------------------
fs.mkdirSync(path.join(outDir, 'music'), { recursive: true });
const assets = [];
const sha = (bytes) => createHash('sha256').update(bytes).digest('hex');
for (const [id, make] of Object.entries(effects)) {
  seed = 0x5eed + id.length * 977;
  const buf = seconds(lengths[id] ?? 0.32);
  make(buf);
  const wav = pcm16(buf);
  const file = path.join(outDir, `${id}.wav`);
  fs.writeFileSync(file, wav);
  assets.push({ id, kind: 'effect', path: `res://assets/audio/pocket/${id}.wav`, sha256: sha(wav), source, rights, duration_ms: Math.round(buf.length / RATE * 1000) });
}
for (const [id, make] of Object.entries(music)) {
  seed = 0x5eed + id.length * 131;
  const wav = pcm16(make(), 0.8);
  const tmp = path.join(outDir, 'music', `${id}.tmp.wav`);
  const mp3 = path.join(outDir, 'music', `${id}.mp3`);
  fs.writeFileSync(tmp, wav);
  // Constant bit rate and no ID3 timestamps keep the encoding repeatable.
  execFileSync('ffmpeg', ['-loglevel', 'error', '-y', '-i', tmp, '-codec:a', 'libmp3lame', '-b:a', '64k', '-ac', '1', '-map_metadata', '-1', '-id3v2_version', '0', '-write_xing', '0', mp3]);
  fs.rmSync(tmp);
  const bytes = fs.readFileSync(mp3);
  assets.push({ id: `music-${id}`, kind: 'music', path: `res://assets/audio/pocket/music/${id}.mp3`, sha256: sha(bytes), source, rights, duration_ms: Math.round((wav.length - 44) / 2 / RATE * 1000) });
}
// Voices are listed by scripts/voice-pocket.py; keep whatever it wrote.
const rightsPath = path.join(outDir, 'audio-rights.json');
const previous = fs.existsSync(rightsPath) ? JSON.parse(fs.readFileSync(rightsPath, 'utf8')) : { assets: [] };
const voices = previous.assets.filter((asset) => asset.kind === 'voice');
fs.writeFileSync(rightsPath, JSON.stringify({ schema: 1, generator_sha256: sha(fs.readFileSync(import.meta.filename)), assets: [...assets, ...voices] }, null, 2) + '\n');
console.log(`wrote ${assets.length} effects and loops (+${voices.length} voices kept) to ${path.relative(root, outDir)}`);

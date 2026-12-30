// Draws every icon a phone asks for from the game's own (game/assets/brand/app-icon.svg). Needs rsvg-convert.
//   node scripts/phone-pictures.mjs
// An iPhone and Android cut the corners themselves, so theirs reach the edges; the rounded one stays for the rest.
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

const root = path.resolve(import.meta.dirname, '..');
const source = fs.readFileSync(path.join(root, 'game/assets/brand/app-icon.svg'), 'utf8');
const defs = source.match(/<defs><linearGradient id="r"[\s\S]*?<\/defs>/)[0];
const gold = source.match(/<linearGradient id="ag"[\s\S]*?<\/linearGradient>/)[0];
const angel = source.match(/<path [^>]*fill="#0c1020"[^>]*\/><path [^>]*fill="url\(#ag\)"\/>/)[0];
const night = '<rect width="512" height="512" fill="url(#n)"/>';
const sun = '<circle cx="256" cy="230" r="186" fill="#e4007c"/>';
const draw = (inside, size, out) => {
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">${defs}<defs>${gold}</defs>${inside}</svg>`;
  const done = spawnSync('rsvg-convert', ['-w', size, '-h', size, '-o', path.join(root, out)], { input: svg });
  if (done.status !== 0) throw new Error(`rsvg-convert: ${done.stderr}`);
};
// Android shows the middle two thirds of its layers and slides them; a mask may cut a tenth of each side of a web icon.
const smaller = (inside, by) => `<g transform="translate(256 256) scale(${by}) translate(-256 -256)">${inside}</g>`;
const long = '<rect x="205" y="500" width="102" height="140" fill="#0c1020"/><rect x="211" y="500" width="90" height="140" fill="#f58a1f"/>';
fs.mkdirSync(path.join(root, 'native/android'), { recursive: true });
draw(night + sun + angel, 180, 'web/rts/icon-180.png');
draw(night + smaller(sun + long + angel, 0.84), 512, 'web/rts/icon-maskable-512.png');
draw(night + sun + angel, 192, 'native/android/icon.png');
draw(night + sun + angel, 512, 'native/android/play-icon-512.png');
draw(night, 432, 'native/android/icon-back.png');
draw(smaller(sun + long + angel, 0.66), 432, 'native/android/icon-front.png');
draw(smaller(long.replace(/#\w{6}/g, '#ffffff') + angel.replace(/<path [^>]*fill="#0c1020"[^>]*\/>/, '').replace('url(#ag)', '#ffffff'), 0.66), 432, 'native/android/icon-one-color.png');

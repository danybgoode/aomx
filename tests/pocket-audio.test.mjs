import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';

const root = path.resolve(import.meta.dirname, '..');
const dir = path.join(root, 'game/assets/audio/pocket');
const rights = JSON.parse(fs.readFileSync(path.join(dir, 'audio-rights.json'), 'utf8'));
const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');
const files = (folder) => fs.readdirSync(folder, { withFileTypes: true }).flatMap((entry) => {
  const full = path.join(folder, entry.name);
  return entry.isDirectory() ? files(full) : /\.(wav|mp3)$/.test(entry.name) ? [full] : [];
});

test('every Pocket sound has a rights line that matches the file', () => {
  assert.equal(rights.schema, 1);
  assert.equal(rights.generator_sha256, sha256(fs.readFileSync(path.join(root, 'scripts/generate-pocket-audio.mjs'))));
  const listed = new Map(rights.assets.map((asset) => [asset.path, asset]));
  for (const file of files(dir)) {
    const res = `res://${path.relative(path.join(root, 'game'), file)}`;
    const asset = listed.get(res);
    assert.ok(asset, `no rights line for ${res}`);
    assert.equal(sha256(fs.readFileSync(file)), asset.sha256, `hash mismatch: ${res}`);
    assert.match(asset.rights, /Project-original|MIT license|^Microsoft Edge read-aloud voice es-MX-/);
    assert.ok(['scripts/generate-pocket-audio.mjs', 'scripts/voice-pocket.py', 'scripts/mexican_voice.py', 'scripts/voice-mexico.py'].includes(asset.source));
    if (res.includes('/voice/es/')) assert.ok(['scripts/mexican_voice.py', 'scripts/voice-mexico.py'].includes(asset.source), `not a Mexican voice: ${asset.line}`);
  }
  for (const id of ['hire', 'upgrade', 'upgrade3', 'hit', 'leak', 'coin', 'card', 'merge', 'boss', 'tip', 'wave', 'win', 'music-pleito', 'music-hora_pico', 'music-turnos', 'music-mudanza']) {
    assert.ok(rights.assets.some((asset) => asset.id === id), `missing ${id}`);
  }
});

test('the club fighters have a recording and a rights line for each of theirs', () => {
  const club = path.join(root, 'game/assets/audio/voice');
  const listed = JSON.parse(fs.readFileSync(path.join(club, 'voice-rights.json'), 'utf8')).assets;
  assert.deepEqual(listed.map((asset) => path.basename(asset.path)).sort(), files(club).map((file) => path.basename(file)).sort());
  for (const asset of listed) assert.equal(sha256(fs.readFileSync(path.join(root, 'game', asset.path.slice('res://'.length)))), asset.sha256, asset.line);
});

test('voiced lines point at files that exist, in both languages', () => {
  const indexPath = path.join(dir, 'voice/index.json');
  if (!fs.existsSync(indexPath)) return;
  const index = JSON.parse(fs.readFileSync(indexPath, 'utf8'));
  for (const lang of ['en', 'es']) {
    for (const [line, res] of Object.entries(index[lang] ?? {})) {
      assert.ok(line.trim().length > 0);
      assert.ok(fs.existsSync(path.join(root, 'game', res.slice('res://'.length))), `missing voice file for ${lang}: ${line}`);
    }
  }
});

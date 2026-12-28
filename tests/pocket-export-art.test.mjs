import test from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';

const game = new URL('../game/', import.meta.url).pathname;
const files = dir => readdirSync(dir, { recursive: true }).map(name => `${dir}/${name}`);

/** The Web build has no null checks: drawing a picture the export left out stops the game. Desktop runs never notice. */
test('every picture a Pocket screen names is in the Pocket export', () => {
  const presets = readFileSync(`${game}export_presets.cfg`, 'utf8').split(/\n(?=\[preset\.\d+\]\n)/).filter(one => /name="Pocket/.test(one));
  assert.ok(presets.length > 0, 'the Pocket presets are found');
  const art = files(`${game}assets`).filter(path => path.endsWith('.png')).map(path => path.slice(game.length));
  const named = new Set(files(`${game}pocket`).filter(path => path.endsWith('.gd'))
    .flatMap(path => [...readFileSync(path, 'utf8').matchAll(/"((?:mq_)?(?:prop|card|trait|event|unit|building)_[a-z0-9_]*[a-z0-9])"/g)].map(match => match[1])));
  assert.ok(named.has('mq_prop_rubble') && named.size > 10);
  for (const preset of presets) {
    const patterns = preset.match(/exclude_filter="([^"]*)"/)[1].split(',').map(one => one.trim()).filter(Boolean)
      .map(one => new RegExp(`^${one.replace(/[.+?^${}()|[\]\\]/g, '\\$&').replace(/\*/g, '.*')}$`));
    for (const id of named) {
      const pictures = art.filter(path => new RegExp(`/(?:mq_|il_)?${id}\\.png$`).test(path));
      if (!pictures.length) continue; // built from parts, or not a picture
      // The Classic style draws the plain name, so the plain picture has to be there too.
      assert.ok(pictures.some(path => path.endsWith(`/${id}.png`)), `${id} only exists in one art style; name that picture directly`);
      assert.ok(pictures.some(path => !patterns.some(pattern => pattern.test(path))), `${id} is drawn in Pocket but ${preset.match(/name="([^"]*)"/)[1]} leaves it out`);
    }
  }
});

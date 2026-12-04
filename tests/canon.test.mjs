import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import test from 'node:test';

const read = path => JSON.parse(readFileSync(new URL(`../game/${path}`, import.meta.url), 'utf8'));
const canon = read('content/canon.v1.json');
const ids = section => new Set(canon[section].map(entry => entry.id));

test('canon references resolve', () => {
  const traits = ids('traits');
  for (const a of canon.archetypes) {
    assert(traits.has(a.class) && traits.has(a.faction), `${a.id} belongs to known traits`);
    assert(canon.ages.some(age => age.id === a.unlock_age), `${a.id} unlocks in a known age`);
  }
  for (const boss of canon.bosses) assert(ids('archetypes').has(boss.archetype), boss.id);
  for (const event of canon.events) for (const effects of Object.values(event.modes)) for (const effect of effects) {
    for (const id of effect.except ?? []) assert(ids('archetypes').has(id), `${event.id} excepts ${id}`);
    if (effect.target?.startsWith('class:')) assert(traits.has(effect.target.slice(6)), `${event.id} targets ${effect.target}`);
  }
  for (const section of ['archetypes', 'traits', 'events', 'ages', 'rivals', 'bosses'])
    assert.equal(ids(section).size, canon[section].length, `${section} ids are unique`);
});

test('every rule a player can read has a plain line beside the joke', () => {
  for (const section of ['archetypes', 'traits', 'events', 'ages', 'bosses']) for (const entry of canon[section]) {
    assert(entry.joke?.trim() && entry.plain?.trim() && entry.joke !== entry.plain, `${section}/${entry.id}`);
    assert(/\d|half|free|everyone|boss|attack|fight|goes|enem|rent|hits|damage|tough/i.test(entry.plain), `${entry.id}: the plain line states a rule`);
  }
});

test('the four RTS ages and four factions match the skirmish rules', () => {
  const skirmish = read('content/skirmish.v1.json');
  assert.deepEqual(canon.ages.map(age => age.id), skirmish.ages.order);
  assert.deepEqual(canon.traits.filter(t => t.kind === 'faction').map(t => t.id).sort(), Object.keys(skirmish.factions).sort());
});

test('canon art exists', { skip: !existsSync(new URL('../game/assets/canon-pack.json', import.meta.url)) }, () => {
  const art = new Set(read('assets/canon-pack.json').assets.map(asset => asset.id));
  for (const a of canon.archetypes) {
    assert(art.has(a.art.portrait), a.art.portrait);
    for (const color of ['blue', 'red']) assert(art.has(`${a.art.sprite}_${color}`), `${a.art.sprite}_${color}`);
  }
  for (const t of canon.traits) assert(art.has(t.art.icon), t.art.icon);
  for (const e of canon.events) assert(art.has(e.art.icon), e.art.icon);
  for (const age of canon.ages) assert(art.has(age.art.stage), age.art.stage);
  for (const boss of canon.bosses) assert(art.has(boss.art.portrait), boss.art.portrait);
});

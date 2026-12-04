// Writes the current simulation hash into the client config. Run after changing
// game/skirmish.gd or game/rules_content.gd; online rooms compare this value.
import { readFileSync, writeFileSync } from 'node:fs';
import { SkirmishVersions } from '../src/multiplayer/versions.mjs';

const file = new URL('../game/alpha_config.gd', import.meta.url);
const source = readFileSync(file, 'utf8');
const pinned = source.replace(/const SIMULATION_HASH := "[0-9a-f]{64}"/, `const SIMULATION_HASH := "${SkirmishVersions.simulationHash}"`);
if (!pinned.includes(SkirmishVersions.simulationHash)) throw new Error('SIMULATION_HASH line not found in game/alpha_config.gd');
writeFileSync(file, pinned);
console.log(SkirmishVersions.simulationHash);

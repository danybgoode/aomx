import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const manifestPath = path.join(root, "game/assets/manifest.v0.1.json");
const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
const cdmx = JSON.parse(fs.readFileSync(path.join(root, "game/assets/cdmx-pack.json"), "utf8"));
const errors = [];
const ids = new Set();
let ownedTexturePixels = 0;

if (manifest.schema_version !== 1) errors.push("unsupported schema_version");
if (manifest.tile_ground_size?.join("x") !== "48x24") errors.push("tile ground geometry mismatch");
if (manifest.simulation_grid?.join("x") !== "40x40") errors.push("simulation grid mismatch");

for (const asset of manifest.assets ?? []) {
  if (ids.has(asset.id)) errors.push("duplicate ID " + asset.id);
  ids.add(asset.id);
  const expectedPrefix = asset.category + "_";
  if (!asset.id?.startsWith(expectedPrefix)) errors.push("bad ID/category " + asset.id);
  for (const key of ["path", "source"]) {
    const value = asset[key];
    if (typeof value !== "string" || !value.startsWith("res://assets/")) {
      errors.push(asset.id + ": bad " + key);
      continue;
    }
    const local = path.join(root, "game", value.slice("res://".length));
    if (!fs.existsSync(local)) {
      errors.push(asset.id + ": missing " + key + " " + value);
      continue;
    }
    if (key === "path") {
      const png = fs.readFileSync(local);
      if (png.subarray(0, 8).toString("hex") !== "89504e470d0a1a0a") {
        errors.push(asset.id + ": not a PNG");
        continue;
      }
      const dimensions = [png.readUInt32BE(16), png.readUInt32BE(20)];
      if (dimensions.join("x") !== asset.canvas?.join("x")) {
        errors.push(asset.id + ": canvas does not match PNG " + dimensions.join("x"));
      }
      if (png[25] !== 6) errors.push(asset.id + ": expected RGBA PNG");
    }
  }
  if (!Array.isArray(asset.pivot) || asset.pivot.length !== 2 ||
      asset.pivot.some((v, i) => !Number.isInteger(v) || v < 0 || v >= asset.canvas[i])) {
    errors.push(asset.id + ": invalid pivot");
  }
  if (!["project-original-ai-assisted", "owner-confirmed-commercial-2026-10-16"].includes(asset.rights)) {
    errors.push(asset.id + ": rights missing");
  }
  if (asset.path?.startsWith("res://assets/render/owned/")) {
    if (!["pilot", "match"].includes(asset.runtime_use)) errors.push(asset.id + ": unapproved runtime role");
    if (asset.anchor !== "ground_center" || asset.footprint?.length !== 2) errors.push(asset.id + ": geometry metadata missing");
    for (const [key, hashKey] of [["source", "source_sha256"], ["path", "export_sha256"]]) {
      const file = typeof asset[key] === "string" ? path.join(root, "game", asset[key].slice("res://".length)) : "";
      if (!fs.existsSync(file) || crypto.createHash("sha256").update(fs.readFileSync(file)).digest("hex") !== asset[hashKey]) {
        errors.push(asset.id + ": " + hashKey + " mismatch");
      }
    }
    if (!asset.export_recipe?.startsWith("scripts/export-owned-art.sh:")) errors.push(asset.id + ": export recipe missing");
    ownedTexturePixels += asset.canvas[0] * asset.canvas[1];
  }
}

if (ownedTexturePixels * 4 > 1024 * 1024) errors.push("owned textures exceed 1 MiB uncompressed RGBA budget");

if (cdmx.schema_version !== 1 || cdmx.tile_ground_size?.join("x") !== "48x24" ||
    cdmx.simulation_grid?.join("x") !== "40x40") errors.push("CDMX pack geometry mismatch");
let cdmxPixels = 0;
for (const asset of cdmx.assets ?? []) {
  if (ids.has(asset.id)) errors.push("duplicate ID " + asset.id);
  ids.add(asset.id);
  if (!asset.id.startsWith(asset.category + "_")) errors.push(asset.id + ": ID/category mismatch");
  if (asset.runtime_use !== "match" || asset.rights !== "project-original-ai-assisted" ||
      asset.states?.join() !== "static" || asset.frame_ms !== 0 ||
      asset.anchor !== (asset.category === "terrain" ? "tile_center" : "ground_center")) {
    errors.push(asset.id + ": contract mismatch");
  }
  if (!Array.isArray(asset.footprint) || asset.footprint.length !== 2 ||
      !Array.isArray(asset.pivot) || asset.pivot.some((v, i) => !Number.isInteger(v) || v < 0 || v >= asset.canvas[i])) {
    errors.push(asset.id + ": geometry metadata missing");
  }
  for (const [key, hashKey] of [["source", "source_sha256"], ["path", "export_sha256"]]) {
    if (!asset[key]?.startsWith("res://assets/")) { errors.push(asset.id + ": bad " + key); continue; }
    const file = path.join(root, "game", asset[key].slice("res://".length));
    if (!fs.existsSync(file)) { errors.push(asset.id + ": missing " + key); continue; }
    const png = fs.readFileSync(file);
    if (png.subarray(0, 8).toString("hex") !== "89504e470d0a1a0a") errors.push(asset.id + ": not a PNG");
    if (crypto.createHash("sha256").update(png).digest("hex") !== asset[hashKey]) errors.push(asset.id + ": " + hashKey + " mismatch");
    if (key === "path") {
      if ([png.readUInt32BE(16), png.readUInt32BE(20)].join("x") !== asset.canvas.join("x") || png[25] !== 6)
        errors.push(asset.id + ": canvas/RGBA mismatch");
      cdmxPixels += asset.canvas[0] * asset.canvas[1];
    }
  }
  if (asset.export_recipe !== `scripts/export-cdmx-art.mjs:${asset.id}`) errors.push(asset.id + ": export recipe missing");
}
const board = JSON.parse(fs.readFileSync(path.join(root, "game/assets/board-pack.json"), "utf8"));
let boardPixels = 0;
for (const asset of board.assets ?? []) {
  if (ids.has(asset.id)) errors.push("duplicate ID " + asset.id);
  ids.add(asset.id);
  if (asset.rights !== "owner-confirmed-commercial-2026-10-16" || !asset.cut_from?.startsWith("references/newArtWork/")) errors.push(asset.id + ": board trace missing");
  for (const [key, hashKey] of [["source", "source_sha256"], ["path", "export_sha256"]]) {
    const file = path.join(root, "game", String(asset[key]).slice("res://".length));
    if (!fs.existsSync(file)) { errors.push(asset.id + ": missing " + key); continue; }
    const png = fs.readFileSync(file);
    if (crypto.createHash("sha256").update(png).digest("hex") !== asset[hashKey]) errors.push(asset.id + ": " + hashKey + " mismatch");
    if (key === "path") {
      if ([png.readUInt32BE(16), png.readUInt32BE(20)].join("x") !== asset.canvas.join("x") || png[25] !== 6) errors.push(asset.id + ": canvas/RGBA mismatch");
      boardPixels += asset.canvas[0] * asset.canvas[1];
    }
  }
}
const canonPack = JSON.parse(fs.readFileSync(path.join(root, "game/assets/canon-pack.json"), "utf8"));
for (const asset of canonPack.assets ?? []) {
  if (ids.has(asset.id)) errors.push("duplicate ID " + asset.id);
  ids.add(asset.id);
  if (asset.rights !== "owner-confirmed-commercial-2026-10-16") errors.push(asset.id + ": rights missing");
  const hash = file => fs.existsSync(file) ? crypto.createHash("sha256").update(fs.readFileSync(file)).digest("hex") : "";
  for (const [source, expectedHash] of Object.entries(asset.sources))
    if (hash(path.join(root, "game", source.slice("res://".length))) !== expectedHash) errors.push(`${asset.id}: source changed ${source}`);
  const file = path.join(root, "game", asset.path.slice("res://".length));
  if (hash(file) !== asset.export_sha256) { errors.push(asset.id + ": export_sha256 mismatch"); continue; }
  const png = fs.readFileSync(file), width = asset.canvas[0] * (asset.frames?.length ?? 1);
  if (png.readUInt32BE(16) !== width || png.readUInt32BE(20) !== asset.canvas[1] || png[25] !== 6) errors.push(asset.id + ": canvas/RGBA mismatch");
  if (asset.category === "unit" && asset.frames?.join() !== "idle,walk_a,walk_b,attack") errors.push(asset.id + ": frames missing");
}
for (const resource of ["comida", "materiales", "varos", "terrenos"])
  if (!ids.has(`prop_site_${resource}`)) errors.push(`resource site ${resource} missing`);
if (boardPixels * 4 > 8 * 1024 * 1024) errors.push("board textures exceed 8 MiB uncompressed RGBA budget");
for (const kind of ["grass", "sidewalk", "asphalt", "plaza"])
  for (let variant = 0; variant < 4; variant++)
    if (!ids.has(`terrain_cdmx_${kind}_${variant}`)) errors.push(`CDMX terrain ${kind}/${variant} missing`);
for (const kind of ["roma_command_post", "barracks", "depot", "housing", "registry"])
  if (!ids.has(`building_cdmx_${kind}`)) errors.push(`CDMX building ${kind} missing`);
for (const kind of ["worker", "melee", "ranged", "armored", "siege"])
  if (!ids.has(`unit_cdmx_${kind}`)) errors.push(`CDMX unit ${kind} missing`);
if (!ids.has("prop_cdmx_cibeles")) errors.push("CDMX Cibeles missing");
if (cdmxPixels * 4 > 1024 * 1024) errors.push("CDMX textures exceed 1 MiB uncompressed RGBA budget");

const expected = [
  ...["grass", "sidewalk", "asphalt", "plaza"].flatMap(
    kind => Array.from({ length: 4 }, (_, i) => "terrain_" + kind + "_" + i)
  ),
  ...["blue", "red"].flatMap(color => [
    "building_command_post_" + color, "building_barracks_" + color,
    "unit_worker_" + color, "unit_melee_" + color, "unit_ranged_" + color
  ]),
  "prop_gold_cart", "prop_jacaranda", "prop_barricade", "prop_plaza_medallion"
];
for (const id of expected) if (!ids.has(id)) errors.push("required asset missing: " + id);
for (const id of ["terrain_owned_000", "terrain_owned_022", "prop_owned_flowers", "building_concept_command_post_blue"]) {
  if (!ids.has(id)) errors.push("owned candidate missing: " + id);
}
for (const direction of ["ne", "nw", "se", "sw"]) {
  for (let frame = 0; frame < 7; frame++) {
    if (!ids.has(`critter_boar_${direction}_idle_${frame}`)) errors.push(`boar ${direction} idle frame ${frame} missing`);
  }
}

// Maqueta: the procedural pack rendered from art/maqueta (scripts/render-maqueta-art.mjs), at 2x.
const maqueta = JSON.parse(fs.readFileSync(path.join(root, "game/assets/maqueta-pack.json"), "utf8"));
const maquetaSources = crypto.createHash("sha256").update(Buffer.concat((maqueta.sources ?? []).map(f => fs.readFileSync(path.join(root, f))))).digest("hex");
if (maqueta.schema_version !== 1 || maqueta.scale !== 2 || maqueta.tile_ground_size?.join("x") !== "48x24") errors.push("Maqueta pack geometry mismatch");
if (maquetaSources !== maqueta.source_sha256) errors.push("Maqueta sources changed: run node scripts/render-maqueta-art.mjs");
let maquetaBytes = 0;
for (const asset of maqueta.assets ?? []) {
  if (ids.has(asset.id)) errors.push("duplicate ID " + asset.id);
  ids.add(asset.id);
  if (!asset.id.startsWith("mq_" + asset.category + "_") && !(asset.category === "icon" && /^mq_(trait|event|age_card)_/.test(asset.id))) errors.push(asset.id + ": ID/category mismatch");
  if (asset.rights !== "project-original-procedural" || asset.runtime_use !== "match" || asset.scale !== 2) errors.push(asset.id + ": contract mismatch");
  if (asset.export_recipe !== `scripts/render-maqueta-art.mjs:${asset.id}`) errors.push(asset.id + ": export recipe missing");
  const file = path.join(root, "game", String(asset.path).slice("res://".length));
  if (!fs.existsSync(file)) { errors.push(asset.id + ": missing path"); continue; }
  const png = fs.readFileSync(file);
  maquetaBytes += png.length;
  if (crypto.createHash("sha256").update(png).digest("hex") !== asset.export_sha256) errors.push(asset.id + ": export_sha256 mismatch");
  const frames = asset.frames?.length ?? 1;
  if (png.readUInt32BE(16) !== asset.canvas[0] * frames || png.readUInt32BE(20) !== asset.canvas[1] || png[25] !== 6) errors.push(asset.id + ": canvas/RGBA mismatch");
  if (asset.canvas.some(v => v % 2) || !Array.isArray(asset.pivot) || asset.pivot.some((v, i) => !Number.isInteger(v) || v < 0 || v >= asset.canvas[i] / 2)) errors.push(asset.id + ": invalid pivot or odd canvas");
  if (asset.category === "unit" && (asset.frames?.join() !== (asset.id.includes("_club") ? "idle,attack" : "idle,walk_a,walk_b,attack") || asset.faces !== "right")) errors.push(asset.id + ": frames missing");
}
if (maquetaBytes > 6 * 1024 * 1024) errors.push("Maqueta pack exceeds its 6 MB budget (RTS and Pocket)");
// Ilustrado CDMX: Hora Pico's hand-drawn cast (owner call 2026-12-11), rendered from art/ilustrado at 3x.
// Every il_ id stands in for the mq_ id of the same name, so each must have one.
const ilustrado = JSON.parse(fs.readFileSync(path.join(root, "game/assets/ilustrado-pack.json"), "utf8"));
const ilustradoSources = crypto.createHash("sha256").update(Buffer.concat((ilustrado.sources ?? []).map(f => fs.readFileSync(path.join(root, f))))).digest("hex");
if (ilustrado.schema_version !== 1 || ilustrado.scale !== 3) errors.push("Ilustrado pack geometry mismatch");
if (ilustradoSources !== ilustrado.source_sha256) errors.push("Ilustrado sources changed: run node scripts/render-ilustrado-art.mjs");
let ilustradoBytes = 0;
for (const asset of ilustrado.assets ?? []) {
  if (ids.has(asset.id)) errors.push("duplicate ID " + asset.id);
  ids.add(asset.id);
  if (!asset.id.startsWith("il_" + asset.category + "_")) errors.push(asset.id + ": ID/category mismatch");
  // A `_bare` variant (the Mirrey without his aviators, slice 31) stands in for the same id without it.
  if (!ids.has("mq_" + asset.id.slice(3).replace("_bare", ""))) errors.push(asset.id + ": stands in for a Maqueta id that doesn't exist");
  if (asset.rights !== "project-original-procedural" || asset.runtime_use !== "match" || asset.scale !== 3) errors.push(asset.id + ": contract mismatch");
  if (asset.export_recipe !== `scripts/render-ilustrado-art.mjs:${asset.id}`) errors.push(asset.id + ": export recipe missing");
  const file = path.join(root, "game", String(asset.path).slice("res://".length));
  if (!fs.existsSync(file)) { errors.push(asset.id + ": missing path"); continue; }
  const png = fs.readFileSync(file);
  ilustradoBytes += png.length;
  if (crypto.createHash("sha256").update(png).digest("hex") !== asset.export_sha256) errors.push(asset.id + ": export_sha256 mismatch");
  const frames = asset.frames?.length ?? 1;
  if (png.readUInt32BE(16) !== asset.canvas[0] * frames || png.readUInt32BE(20) !== asset.canvas[1] || png[25] !== 6) errors.push(asset.id + ": canvas/RGBA mismatch");
  if (asset.canvas.some(v => v % 3) || !Array.isArray(asset.pivot) || asset.pivot.some((v, i) => !Number.isInteger(v) || v < 0 || v >= asset.canvas[i] / 3)) errors.push(asset.id + ": invalid pivot or canvas");
  if (asset.category === "unit" && (asset.frames?.join() !== (asset.id.includes("_club") ? "idle,attack" : "idle,walk_a,walk_b,attack") || asset.faces !== "right")) errors.push(asset.id + ": frames missing");
}
if (ilustradoBytes > 3 * 1024 * 1024) errors.push("Ilustrado pack exceeds its 3 MB budget");
// Pixel art, the RTS default: the street (juego.py) and the crew (hoja.py). Every character has a still and a
// sheet per club, and every action in the five drawn directions; every Maqueta sprite has a pixel twin.
const pixel = JSON.parse(fs.readFileSync(path.join(root, "game/assets/pixel-pack.json"), "utf8"));
if (pixel.schema_version !== 1 || pixel.tile_ground_size?.join("x") !== "48x24") errors.push("Pixel pack geometry mismatch");
for (const asset of pixel.assets ?? []) {
  if (ids.has(asset.id)) errors.push("duplicate ID " + asset.id);
  ids.add(asset.id);
  if (!(asset.category === "unit" ? /^px_unit_[a-z]+_(blue|red)$/ : /^px_[a-z0-9_]+$/).test(asset.id) || asset.rights !== "project-original-procedural" || asset.export_recipe !== `art/pixel/${asset.category === "unit" ? "hoja" : "juego"}.py`) errors.push(asset.id + ": contract mismatch");
  const png = fs.readFileSync(path.join(root, "game", String(asset.path).slice("res://".length)));
  if (crypto.createHash("sha256").update(png).digest("hex") !== asset.export_sha256) errors.push(asset.id + ": export_sha256 mismatch");
  // Something you walk through is one drawing per tile, in rows of twenty.
  const drawings = asset.frames?.length ?? 1, across = asset.pieces ? Math.min(20, drawings) : drawings;
  if (png.readUInt32BE(16) !== asset.canvas[0] * across || png.readUInt32BE(20) !== asset.canvas[1] * Math.ceil(drawings / across)) errors.push(asset.id + ": canvas mismatch");
}
const crew = {taquero: ["chop", "serve"], foraneo: ["work", "carry"], asambleista: ["chop", "serve"], godin: ["chop", "serve"], mirrey: ["chop", "serve"], broker: ["chop", "serve"], barista: ["chop"], cocinera: ["chop"], alebrije: ["chop", "serve"], trajinera: ["chop", "serve", "sail", "volley"], molcajete: null, nota: null, bicitaxista: ["carry", "steal"], avion: null, aviso: null};
// They only pass by: one sheet each, no club, no trade.
const passersby = {ella: ["idle", "walk", "pose", "film", "check"], el: ["idle", "walk", "pose", "film", "check"]};
// Match day and the school visit bring their own.
for (const who of ["once", "doce", "arbitro"]) passersby[who] = ["idle", "walk", "kick", "cheer"];
for (const who of ["nina", "nino", "nina2", "nino2"]) passersby[who] = ["idle", "walk", "write", "point", "jump"];
for (const who of ["emo", "emo2", "punk", "punk2"]) passersby[who] = ["idle", "walk", "yell", "pose", "dance"];
for (const who of ["canto", "canto2"]) passersby[who] = ["idle", "walk", "play"];
passersby.maestra = ["idle", "walk", "call"];
if (Object.keys({...crew, ...passersby}).sort().join() !== Object.keys(pixel.actors ?? {}).sort().join()) errors.push("pixel crew mismatch");
for (const [who, actor] of Object.entries(pixel.actors ?? {})) for (const color of passersby[who] ? ["street"] : ["blue", "red"]) {
  if (crew[who] && !ids.has(`px_unit_${who}_${color}`)) errors.push(`pixel ${who}/${color} still missing`);
  const png = fs.readFileSync(path.join(root, `game/assets/render/pixel/${who}_${color}.png`));
  for (const act of passersby[who] ?? (crew[who] ? ["idle", "walk", "hurt", "defeat", "party", "salute", "flourish", ...crew[who]] : ["idle"])) for (const side of ["S", "SE", "E", "NE", "N"]) {
    const strip = actor.acts[act]?.[side];
    if (!strip?.length) errors.push(`pixel ${who} ${act}/${side} missing`);
    else if (strip.some(([x, y, w, h, , , ms]) => x + w > png.readUInt32BE(16) || y + h > png.readUInt32BE(20) || ms <= 0)) errors.push(`pixel ${who} ${act}/${side} leaves its sheet`);
  }
}
for (const id of [...ids]) if (/^mq_(building|prop|terrain|critter)_/.test(id) && !/^mq_prop_(block_|gold_cart)/.test(id) && !ids.has(id.replace("mq_", "px_"))) errors.push(id + ": no pixel twin");
for (const kind of ["worker", "melee", "ranged", "armored", "siege", "bicitaxi", "support"]) for (const color of ["blue", "red"]) for (let tier = 1; tier <= 3; tier++)
  if (!ids.has(`mq_unit_${kind}_${color}_t${tier}`)) errors.push(`Maqueta unit ${kind}/${color}/t${tier} missing`);
for (const kind of ["roma_command_post", "barracks", "depot", "housing", "registry"]) for (const state of ["", "_d1", "_d2"])
  if (!ids.has(`mq_building_${kind}${state}`)) errors.push(`Maqueta building ${kind}${state} missing`);
for (const kind of ["grass", "sidewalk", "asphalt", "plaza"]) for (let variant = 0; variant < 4; variant++)
  if (!ids.has(`mq_terrain_${kind}_${variant}`)) errors.push(`Maqueta terrain ${kind}/${variant} missing`);
for (const arch of ["foraneo", "bicitaxista", "ciclista", "repartidor", "godin", "asambleista", "barista", "taquero", "contadora", "mirrey", "influencer", "broker"]) {
  for (const color of ["blue", "red"]) for (const tier of ["", "_t2", "_t3"]) if (!ids.has(`mq_unit_canon_${arch}_${color}${tier}`)) errors.push(`Maqueta Pocket unit ${arch}/${color}${tier} missing`);
  if (!ids.has(`mq_card_${arch}`)) errors.push(`Maqueta card ${arch} missing`);
}
// The clubs' own people in the RTS (Canon.CLUB_UNITS) exist in both looks.
for (const arch of ["cocinera", "alebrije", "trajinera"]) for (const color of ["blue", "red"]) for (const tier of ["", "_t2", "_t3"])
  if (!ids.has(`mq_unit_canon_${arch}_${color}${tier}`)) errors.push(`Maqueta club unit ${arch}/${color}${tier} missing`);
for (const id of canonPack.assets.filter(a => ["icon", "stage", "card"].includes(a.category)).map(a => "mq_" + a.id))
  if (!ids.has(id)) errors.push("Maqueta Pocket art missing: " + id);
for (const id of ["mq_critter_firulais", "mq_critter_tlacuache", "mq_critter_palomas", "mq_prop_cibeles", "mq_prop_plaza_medallion", "mq_prop_rubble", "mq_prop_jacaranda", "mq_prop_food_field", "mq_prop_barricade", "mq_prop_owned_flowers",
  ...["comida", "materiales", "varos", "terrenos"].map(r => "mq_prop_site_" + r)])
  if (!ids.has(id)) errors.push("Maqueta prop missing: " + id);

if (errors.length) {
  console.error(errors.join("\n"));
  process.exit(1);
}
console.log("Art manifest OK: " + ids.size + " RGBA textures, " + ownedTexturePixels * 4 + " owned and " + cdmxPixels * 4 + " CDMX RGBA bytes, " + (manifest.procedural?.length ?? 0) + " procedural cues, " + (maqueta.assets?.length ?? 0) + " Maqueta sprites (" + (maquetaBytes / 1048576).toFixed(2) + " MB).");

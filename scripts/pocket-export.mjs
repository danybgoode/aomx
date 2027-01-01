// Builds La Roma Pocket for the Web from the committed game tree.
//
//   GODOT_BIN=/path/to/Godot AOMX_PUBLIC_MATCH_URL=https://host npm run pocket:export
//
// Same source as the RTS, different front door: the main scene, name, save folder and
// build ID are set in a temporary copy, so the RTS export never changes.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';

const root = path.resolve(import.meta.dirname, '..');
const godot = process.env.GODOT_BIN ?? 'godot';
const endpoint = process.env.AOMX_PUBLIC_MATCH_URL ?? '';
// Public play is measured (track-launch-play-funnel, 2026-12-13): events go to the public ingest on the same
// host as the match service unless AOMX_PUBLIC_INGEST_URL names another HTTPS origin. Without a host, the
// build has no endpoint and keeps its play on the device.
const ingestOrigin = process.env.AOMX_PUBLIC_INGEST_URL ?? process.env.AOMX_PUBLIC_MATCH_URL ?? '';
if (ingestOrigin && (new URL(ingestOrigin).origin !== ingestOrigin || new URL(ingestOrigin).protocol !== 'https:')) throw new Error('AOMX_PUBLIC_INGEST_URL must be one exact HTTPS origin');
const ingestEndpoint = ingestOrigin ? `${ingestOrigin}/v1/events` : '';
if (endpoint && (new URL(endpoint).origin !== endpoint || new URL(endpoint).protocol !== 'https:')) throw new Error('AOMX_PUBLIC_MATCH_URL must be one exact HTTPS origin');
const run = (command, args, options = {}) => {
  let result = spawnSync(command, args, { stdio: 'inherit', ...options });
  // Godot 4.7.2 now and then crashes while importing (signal 11), before anything is packaged; a second go works.
  for (let again = 0; again < 2 && result.signal && args.includes('--import'); again++) result = spawnSync(command, args, { stdio: 'inherit', ...options });
  if (result.status !== 0) throw new Error(`${command} exited ${result.status ?? result.error?.message}`);
};
const git = args => spawnSync('git', args, { cwd: root, encoding: 'utf8' }).stdout.trim();
const sha = git(['rev-parse', '--short=12', 'HEAD']);
const dirty = git(['status', '--porcelain', '--', 'game', 'src', ':(exclude)game/tests', ':(exclude,glob)**/*.uid']);
if (dirty && process.env.AOMX_ALLOW_DIRTY !== '1') throw new Error(`Refusing to export ${sha} with uncommitted game or source changes:\n${dirty}\nCommit them, or set AOMX_ALLOW_DIRTY=1 for a throwaway local build.`);
const buildId = `pocket-${sha}${dirty ? '-dirty' : ''}`;
const work = fs.mkdtempSync(path.join(os.tmpdir(), 'aomx-pocket-'));
const game = path.join(work, 'game');
const output = path.join(root, 'dist', 'pocket');
try {
  fs.cpSync(path.join(root, 'game'), game, { recursive: true, filter: source => !source.includes(`${path.sep}.godot`) && !source.includes(`${path.sep}tests`) });
  const project = path.join(game, 'project.godot');
  const replace = (from, to) => {
    const text = fs.readFileSync(project, 'utf8');
    if (!text.includes(from)) throw new Error(`project.godot no longer contains ${from}`);
    fs.writeFileSync(project, text.replace(from, to));
  };
  replace('config/name="Battle for La Roma — RTS Prototype"', 'config/name="Battle for La Roma Pocket"');
  replace('run/main_scene="res://skirmish_main.tscn"', 'run/main_scene="res://pocket/pocket.tscn"');
  // The Ángel's drawing isn't packed in Pocket; its browser pictures are copied in after the export.
  replace('config/icon="res://assets/brand/app-icon.svg"\n', '');
  replace('config/custom_user_dir_name="BattleForLaRomaPrototype"', 'config/custom_user_dir_name="LaRomaPocketExportQA"');
  replace('window/size/viewport_width=1280', 'window/size/viewport_width=390');
  replace('window/size/viewport_height=800', 'window/size/viewport_height=844');
  replace('window/size/window_width_override=1280', 'window/size/window_width_override=390');
  replace('window/size/window_height_override=800', 'window/size/window_height_override=844\nwindow/handheld/orientation=1');
  fs.writeFileSync(path.join(game, 'alpha_config.gd'), `extends RefCounted\nconst ENDPOINT := ${JSON.stringify(ingestEndpoint)}\nconst MATCH_ENDPOINT := ${JSON.stringify(endpoint)}\nconst TEST_ACCOUNT := false\nconst CHANNEL := "public"\nconst BUILD_ID := ${JSON.stringify(buildId)}\nconst SIMULATION_HASH := ""\n`);
  run(godot, ['--headless', '--path', game, '--import']);
  const smoke = path.join(game, 'pocket_smoke.gd');
  fs.writeFileSync(smoke, `extends SceneTree
func _initialize() -> void:
  call_deferred("verify")
func need(ok: bool, what: String) -> void:
  if not ok:
    printerr("Pocket smoke failed: ", what)
    quit(1)
func verify() -> void:
  var hub = load("res://pocket/pocket.tscn").instantiate()
  hub.room_nudges = false
  root.add_child(hub)
  await process_frame
  need(hub.find_children("Mode_*", "Button", true, false).size() == 5, "hub lists the modes")
  TranslationServer.set_locale("es")
  need(hub.tr("FIGHT!") == "¡PLEITO!", "Spanish catalog loads")
  for mode in hub.MODES:
    if hub.mode_enabled(mode):
      hub.open_mode(mode.id)
      await process_frame
      need(hub.screen.get_script() != null and hub.screen.get_script().resource_path == mode.scene, mode.id + " opens")
  var run = load("res://pocket/pleito/bot.gd").play(7)
  need(load("res://pocket/pleito/run.gd").verify(run.recording()).ok, "a recorded run verifies")
  print("POCKET_SMOKE_OK")
  quit()
`);
  const checked = spawnSync(godot, ['--headless', '--path', game, '--script', 'res://pocket_smoke.gd'], { encoding: 'utf8' });
  process.stdout.write(checked.stdout + checked.stderr);
  if (checked.status !== 0 || !checked.stdout.includes('POCKET_SMOKE_OK')) throw new Error('Pocket smoke did not pass');
  fs.rmSync(smoke);
  replace('config/custom_user_dir_name="LaRomaPocketExportQA"', 'config/custom_user_dir_name="LaRomaPocket"');
  const web = path.join(work, 'web');
  fs.mkdirSync(web);
  fs.mkdirSync(output, { recursive: true });
  run(godot, ['--headless', '--path', game, '--export-release', 'Pocket Web', path.join(web, 'index.html')]);
  // Without an icon in the project Godot writes its own robot, and that is what the browser tab showed.
  for (const [from, to] of [['pwa-192.png', 'index.icon.png'], ['apple-touch-icon.png', 'index.apple-touch-icon.png']]) {
    if (!fs.existsSync(path.join(web, to))) throw new Error(`Pocket export no longer writes ${to}`);
    fs.copyFileSync(path.join(root, 'landing/static', from), path.join(web, to));
  }
  const webZip = path.join(output, `la-roma-${buildId}-web.zip`);
  fs.rmSync(webZip, { force: true });
  run('zip', ['-X', '-q', '-r', webZip, '.'], { cwd: web });
  const canon = JSON.parse(fs.readFileSync(path.join(root, 'game/content/canon.v1.json'), 'utf8'));
  const manifest = { build_id: buildId, commit: sha, product: 'Battle for La Roma Pocket', canon: canon.canon_id, locales: ['es', 'en'], source_clean: !dirty, match_endpoint: endpoint,
    web: { file: path.basename(webZip), bytes: fs.statSync(webZip).size, sha256: createHash('sha256').update(fs.readFileSync(webZip)).digest('hex') } };
  fs.writeFileSync(path.join(output, `${buildId}.json`), JSON.stringify(manifest, null, 2) + '\n');
  console.log(JSON.stringify(manifest, null, 2));
} finally {
  fs.rmSync(work, { recursive: true, force: true });
}

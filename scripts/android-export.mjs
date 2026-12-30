// Builds the RTS for Android from the committed game tree: an APK to install by hand and an AAB for Google Play.
//
//   GODOT_BIN=/path/to/Godot AOMX_PUBLIC_MATCH_URL=https://host npm run android:export
//
// Needs OpenJDK 17 (AOMX_JAVA_HOME) and an Android SDK with platform 36 and build tools 36.1.0 (AOMX_ANDROID_SDK).
// The signing key and its password live outside the repo, in AOMX_ANDROID_KEYS (default ~/.config/la-roma-android).
// Without them it signs with a throwaway key and says so: good for an emulator, not for a player.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { SkirmishVersions } from '../src/multiplayer/versions.mjs';

export const PACKAGE = 'com.battleforlaroma.rts';
const root = path.resolve(import.meta.dirname, '..');
const godot = process.env.GODOT_BIN ?? 'godot';
const java = process.env.AOMX_JAVA_HOME ?? '/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home';
const sdk = process.env.AOMX_ANDROID_SDK ?? '/opt/homebrew/share/android-commandlinetools';
const keys = process.env.AOMX_ANDROID_KEYS ?? path.join(os.homedir(), '.config/la-roma-android');
const host = process.env.AOMX_PUBLIC_MATCH_URL ?? '';
if (!host || new URL(host).origin !== host || new URL(host).protocol !== 'https:') throw new Error('AOMX_PUBLIC_MATCH_URL must be one exact HTTPS origin');
const ingest = process.env.AOMX_PUBLIC_INGEST_URL ?? host;
if (new URL(ingest).origin !== ingest || new URL(ingest).protocol !== 'https:') throw new Error('AOMX_PUBLIC_INGEST_URL must be one exact HTTPS origin');
for (const [what, file] of [['OpenJDK 17', path.join(java, 'bin/keytool')], ['Android platform 36', path.join(sdk, 'platforms/android-36')], ['Android build tools 36.1.0', path.join(sdk, 'build-tools/36.1.0/apksigner')]]) {
  if (!fs.existsSync(file)) throw new Error(`${what} is missing: ${file}`);
}
const git = (...args) => spawnSync('git', args, { cwd: root, encoding: 'utf8' }).stdout.trim();
const sha = git('rev-parse', '--short=12', 'HEAD');
const dirty = git('status', '--porcelain', '--', 'game', 'src', 'native', ':(exclude)game/tests', ':(exclude,glob)**/*.uid');
if (dirty && process.env.AOMX_ALLOW_DIRTY !== '1') throw new Error(`Refusing to export ${sha} with uncommitted changes:\n${dirty}`);
const buildId = `android-${sha}${dirty ? '-dirty' : ''}`;
// Google Play only takes a higher number each time; the count of commits on main always grows.
const code = Number(git('rev-list', '--count', 'HEAD'));

const work = fs.mkdtempSync(path.join(os.tmpdir(), 'aomx-android-'));
const game = path.join(work, 'game');
const output = path.join(root, 'dist/android');
const home = path.join(work, 'home');
const run = (command, args, options = {}) => {
  const done = spawnSync(command, args, { encoding: 'utf8', maxBuffer: 1 << 28, ...options });
  if (done.status !== 0 || done.error) throw new Error(`${path.basename(command)} ${args[0]} failed (${done.status ?? done.error?.message}):\n${`${done.stdout}${done.stderr}`.slice(-4000)}`);
  return done.stdout;
};
try {
  fs.cpSync(path.join(root, 'game'), game, { recursive: true, filter: source => !source.includes(`${path.sep}.godot`) && !source.includes(`${path.sep}tests`) });
  fs.cpSync(path.join(root, 'native/android'), path.join(game, 'android_icons'), { recursive: true });
  fs.copyFileSync(path.join(root, 'web/rts/logo.png'), path.join(game, 'android_icons/logo.png'));

  const project = path.join(game, 'project.godot');
  const replace = (file, from, to) => {
    const text = fs.readFileSync(file, 'utf8');
    if (!text.includes(from)) throw new Error(`${path.basename(file)} no longer contains ${from}`);
    fs.writeFileSync(file, text.replace(from, () => to));
  };
  replace(project, 'config/name="Battle for La Roma — RTS Prototype"', 'config/name="Battle for La Roma"\nconfig/quit_on_go_back=false\nboot_splash/bg_color=Color(0.0902, 0.0627, 0.1608, 1)\nboot_splash/show_image=true\nboot_splash/stretch_mode=0\nboot_splash/image="res://android_icons/logo.png"');
  replace(project, 'config/custom_user_dir_name="BattleForLaRomaPrototype"', 'config/custom_user_dir_name="BattleForLaRomaPublic"');
  // 6 follows the phone, upright or on either side.
  replace(project, 'window/stretch/mode="disabled"', 'window/stretch/mode="disabled"\nwindow/handheld/orientation=6');
  fs.writeFileSync(path.join(game, 'alpha_config.gd'), `extends RefCounted\nconst ENDPOINT := ${JSON.stringify(`${ingest}/v1/events`)}\nconst MATCH_ENDPOINT := ${JSON.stringify(host)}\nconst TEST_ACCOUNT := ${process.env.AOMX_ANDROID_TEST === '1'}\nconst CHANNEL := "public"\nconst BUILD_ID := ${JSON.stringify(buildId)}\nconst SIMULATION_HASH := ${JSON.stringify(SkirmishVersions.simulationHash)}\n`);

  // The Android preset takes the Web's list of what stays out, and everything that only a build needs to know.
  const presets = path.join(game, 'export_presets.cfg');
  const text = fs.readFileSync(presets, 'utf8');
  const leftOut = text.match(/name="Web"[\s\S]*?exclude_filter="([^"]*)"/)[1];
  const number = Number(text.match(/\[preset\.(\d+)\]\s+name="Android"/)?.[1]);
  if (!Number.isInteger(number)) throw new Error('There is no Android preset');
  const options = format => ({ 'gradle_build/use_gradle_build': true, 'gradle_build/export_format': format, 'gradle_build/target_sdk': '"36"',
    // By hand the whole file travels, so it goes packed; Google Play packs it by itself and sends each phone only its half.
    'gradle_build/compress_native_libraries': format === 0,
    'package/unique_name': `"${PACKAGE}"`, 'package/name': '"Battle for La Roma"', 'package/signed': true, 'version/code': code, 'version/name': `"1.0.${code}"`,
    'architectures/armeabi-v7a': true, 'architectures/arm64-v8a': true, 'architectures/x86': false, 'architectures/x86_64': false,
    'launcher_icons/main_192x192': '"res://android_icons/icon.png"', 'launcher_icons/adaptive_foreground_432x432': '"res://android_icons/icon-front.png"',
    'launcher_icons/adaptive_background_432x432': '"res://android_icons/icon-back.png"', 'launcher_icons/adaptive_monochrome_432x432': '"res://android_icons/icon-one-color.png"',
    'screen/immersive_mode': true, 'screen/edge_to_edge': true, 'user_data_backup/allow': true,
    'permissions/internet': true, 'permissions/access_network_state': true, 'permissions/vibrate': true });
  const preset = format => {
    const start = text.indexOf(`[preset.${number}]`);
    const next = text.indexOf(`[preset.${number + 1}]`);
    const mine = `[preset.${number}]\n\nname="Android"\nplatform="Android"\nrunnable=true\nadvanced_options=true\ndedicated_server=false\nexport_filter="all_resources"\ninclude_filter=""\nexclude_filter="${leftOut}"\nexport_path=""\nencrypt_pck=false\nencrypt_directory=false\n\n[preset.${number}.options]\n\n${Object.entries(options(format)).map(([key, value]) => `${key}=${value}`).join('\n')}\n\n`;
    fs.writeFileSync(presets, text.slice(0, start) + mine + (next < 0 ? '' : text.slice(next)));
  };

  // Godot reads the SDK's place from the editor's settings: it gets a home of its own, and yours stays as it is.
  const support = process.platform === 'darwin' ? 'Library/Application Support/Godot' : '.local/share/godot';
  const settings = process.platform === 'darwin' ? path.join(home, support) : path.join(home, '.config/godot');
  fs.mkdirSync(path.join(home, support), { recursive: true });
  fs.mkdirSync(settings, { recursive: true });
  fs.symlinkSync(path.join(os.homedir(), support, 'export_templates'), path.join(home, support, 'export_templates'));
  const version = run(godot, ['--version']).split('.').slice(0, 2).join('.');
  fs.writeFileSync(path.join(settings, `editor_settings-${version}.tres`), `[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/java_sdk_path = "${java}"\nexport/android/android_sdk_path = "${sdk}"\nexport/android/shutdown_adb_on_exit = false\n`);

  const real = fs.existsSync(path.join(keys, 'key.jks'));
  const key = real ? path.join(keys, 'key.jks') : path.join(work, 'throwaway.jks');
  const word = real ? fs.readFileSync(path.join(keys, 'password'), 'utf8').trim() : 'throwaway';
  if (!real) run(path.join(java, 'bin/keytool'), ['-genkeypair', '-keystore', key, '-storepass', word, '-keypass', word, '-alias', 'laroma', '-keyalg', 'RSA', '-keysize', '2048', '-validity', '30', '-dname', 'CN=throwaway']);
  const env = { ...process.env, HOME: home, JAVA_HOME: java, ANDROID_HOME: sdk, GRADLE_USER_HOME: process.env.GRADLE_USER_HOME ?? path.join(os.homedir(), '.gradle'),
    GODOT_ANDROID_KEYSTORE_RELEASE_PATH: key, GODOT_ANDROID_KEYSTORE_RELEASE_USER: 'laroma', GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD: word };

  fs.mkdirSync(output, { recursive: true });
  run(godot, ['--headless', '--path', game, '--import'], { env });
  const made = {};
  for (const [kind, format] of [['apk', 0], ['aab', 1]]) {
    if (process.env.AOMX_ANDROID_ONLY && process.env.AOMX_ANDROID_ONLY !== kind) continue;
    preset(format);
    const file = path.join(output, `battle-for-la-roma-${buildId}.${kind}`);
    fs.rmSync(file, { force: true });
    const log = run(godot, ['--headless', '--path', game, ...(fs.existsSync(path.join(game, 'android/build')) ? [] : ['--install-android-build-template']), '--export-release', 'Android', file], { env });
    if (!fs.existsSync(file)) throw new Error(`Godot said it was done, but there is no ${kind}:\n${log.slice(-4000)}`);
    made[kind] = { file: path.basename(file), bytes: fs.statSync(file).size, sha256: createHash('sha256').update(fs.readFileSync(file)).digest('hex') };
  }
  if (made.apk) {
    const apk = path.join(output, made.apk.file);
    const badge = run(path.join(sdk, 'build-tools/36.1.0/aapt2'), ['dump', 'badging', apk]);
    for (const must of [`name='${PACKAGE}'`, `versionCode='${code}'`, "targetSdkVersion:'36'", 'arm64-v8a']) if (!badge.includes(must)) throw new Error(`The APK does not say ${must}`);
    made.apk.permissions = [...badge.matchAll(/uses-permission: name='([^']+)'/g)].map(found => found[1]);
    // Newer phones load memory in pages of 16 KB; Google Play asks for it.
    run(path.join(sdk, 'build-tools/36.1.0/zipalign'), ['-c', '-P', '16', '4', apk]);
    made.apk.signer = run(path.join(sdk, 'build-tools/36.1.0/apksigner'), ['verify', '--print-certs', apk], { env }).match(/SHA-256 digest: (\w+)/)?.[1];
  }
  const manifest = { build_id: buildId, commit: sha, package: PACKAGE, version_code: code, real_key: real, source_clean: !dirty, match_endpoint: host, simulation_hash: SkirmishVersions.simulationHash, ...made };
  fs.writeFileSync(path.join(output, `${buildId}.json`), `${JSON.stringify(manifest, null, 2)}\n`);
  console.log(JSON.stringify(manifest, null, 2));
  if (!real) console.log(`Signed with a throwaway key: there is none in ${keys}. Not for players.`);
} finally {
  fs.rmSync(work, { recursive: true, force: true });
}

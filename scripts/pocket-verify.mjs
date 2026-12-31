#!/usr/bin/env node
// Verifies a La Roma Pocket release.
//
//   npm run pocket:verify -- --before-upload   checks the local package
//   npm run pocket:verify                      checks what itch.io serves
//
// AOMX_POCKET_ITCH names the page (default danybgoode/la-roma-pocket). See docs/release/public-release-runbook.md.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { compareTrees, fileHashes, parseButlerStatus } from './public-verify.mjs';

const root = path.resolve(import.meta.dirname, '..');
const page = process.env.AOMX_POCKET_ITCH ?? 'danybgoode/la-roma-pocket';
const channel = 'html5-pocket';
const args = process.argv.slice(2);
const sh = (cmd, argv) => { const r = spawnSync(cmd, argv, { encoding: 'utf8', cwd: root, maxBuffer: 1 << 28 }); return { ok: r.status === 0, out: `${r.stdout ?? ''}${r.stderr ?? ''}`.trim() }; };
const buildId = args.includes('--build') ? args[args.indexOf('--build') + 1] : `pocket-${sh('git', ['rev-parse', '--short=12', 'HEAD']).out}`;
const dist = path.join(root, 'dist/pocket');
const manifest = JSON.parse(fs.readFileSync(path.join(dist, `${buildId}.json`), 'utf8'));
const work = fs.mkdtempSync(path.join(os.tmpdir(), 'aomx-pocket-verify-'));
const checks = [];
const record = (name, ok, detail = '') => { checks.push({ name, ok, detail }); console.log(`${ok ? 'ok  ' : 'FAIL'}  ${name}${detail ? ` — ${detail}` : ''}`); };
try {
  const zip = path.join(dist, manifest.web.file);
  const hash = fs.existsSync(zip) ? createHash('sha256').update(fs.readFileSync(zip)).digest('hex') : '';
  record('web package matches manifest', hash === manifest.web.sha256, manifest.web.file);
  record('manifest is from a clean tree', manifest.source_clean === true);
  record('download stays phone-sized', manifest.web.bytes < 25 * 1024 * 1024, `${(manifest.web.bytes / 1048576).toFixed(1)} MB`);
  const local = path.join(work, 'local');
  fs.mkdirSync(local);
  sh('unzip', ['-q', zip, '-d', local]);
  const html = fs.readFileSync(path.join(local, 'index.html'), 'utf8');
  record('page is set up for touch', /viewport/.test(html) && /touch-action:none/.test(html) && /Battle for La Roma Pocket/.test(html));
  if (!args.includes('--before-upload')) {
    const butler = [process.env.BUTLER_BIN, path.join(os.homedir(), '.local/share/butler/butler'), 'butler'].find(bin => bin && sh(bin, ['-V']).ok);
    if (!butler) throw new Error('butler not found: see the runbook');
    const row = parseButlerStatus(sh(butler, ['status', page]).out)[channel];
    record(`${channel} serves ${buildId}`, !!row && row.processed && row.version === buildId, row ? `build #${row.build}, ${row.version}` : 'channel not listed');
    const fetched = path.join(work, 'fetched');
    const got = sh(butler, ['fetch', `${page}:${channel}`, fetched]);
    const diff = got.ok ? compareTrees(fileHashes(local), fileHashes(fetched)) : { ok: false, files: 0 };
    record('what players download matches the package', diff.ok, got.ok ? `${diff.files} files` : got.out.slice(-160));
    const url = `https://${page.split('/')[0]}.itch.io/${page.split('/')[1]}`;
    const status = await fetch(url, { signal: AbortSignal.timeout(20000) }).then(r => r.status, () => 0);
    record(`page ${url}`, status === 200, String(status));
  }
  const ok = checks.every(check => check.ok);
  fs.writeFileSync(path.join(dist, `${buildId}-verify-${args.includes('--before-upload') ? 'before' : 'after'}-upload.json`), JSON.stringify({ build: buildId, ok, checks }, null, 2) + '\n');
  console.log(ok ? `\nall ${checks.length} checks passed` : '\nverification failed');
  process.exitCode = ok ? 0 : 1;
} finally {
  fs.rmSync(work, { recursive: true, force: true });
}

import { spawn } from 'node:child_process';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const PREFIX = 'AOMX_POCKET:';

/** Re-simulates submitted pocket runs with the pinned headless Godot, one at a time. */
export class GodotPocketVerifier {
  constructor({ godotBin, gamePath, timeoutMs = 30000, yielding = false, spawnProcess = spawn } = {}) {
    if (!godotBin || !gamePath) throw new Error('godotBin and gamePath are required');
    Object.assign(this, { godotBin, gamePath, timeoutMs, yielding, spawnProcess });
    this.queue = Promise.resolve();
  }

  verify(recording) {
    const next = this.queue.then(() => this.#run(recording));
    this.queue = next.catch(() => {});
    return next;
  }

  async #run(recording) {
    const dir = await mkdtemp(join(tmpdir(), 'aomx-pocket-'));
    const file = join(dir, 'run.json');
    try {
      await writeFile(file, JSON.stringify(recording), { mode: 0o600 });
      // A long match takes a while to play again: it gives way to whoever is playing live.
      const [command, ...first] = this.yielding ? ['nice', '-n', '19', this.godotBin] : [this.godotBin];
      const child = this.spawnProcess(command,
        [...first, '--headless', '--path', this.gamePath, '--script', 'res://pocket/verify_cli.gd', '--', file],
        { stdio: ['ignore', 'pipe', 'pipe'], env: { ...process.env, HOME: process.env.HOME ?? dir } });
      let stdout = '';
      child.stdout.on('data', data => { stdout = (stdout + data).slice(-1 << 20); });
      child.stderr.on('data', () => {});
      const code = await new Promise((resolve, reject) => {
        const timer = setTimeout(() => { child.kill('SIGKILL'); reject(new Error('verify_timeout')); }, this.timeoutMs);
        child.once('error', error => { clearTimeout(timer); reject(error); });
        child.once('exit', status => { clearTimeout(timer); resolve(status); });
      });
      const line = stdout.split('\n').find(text => text.startsWith(PREFIX));
      if (code !== 0 || !line) throw new Error(`verify_failed_${code}`);
      return JSON.parse(line.slice(PREFIX.length));
    } finally {
      await rm(dir, { recursive: true, force: true });
    }
  }
}

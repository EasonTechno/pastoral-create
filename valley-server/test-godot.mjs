import { spawn } from 'node:child_process';
import { existsSync, mkdirSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import { start } from './server.mjs';

const exe = process.argv.slice(2).find((arg) => !arg.startsWith('--')) || 'godot';
const dataDir = mkdtempSync(join(existsSync(tmpdir()) ? tmpdir() : import.meta.dirname, 'valley-godot-'));
const service = await start({ port: 0, dataDir: join(dataDir, 'server') });
const session = process.argv.includes('--session');
const eight = process.argv.includes('--eight');
let waiting = 0;
const children = new Set();
let shutdown;
function launch(role, code = '', onCode = () => {}) {
  return new Promise((ok, fail) => {
    const home = join(dataDir, role);
    mkdirSync(home, { mode: 0o700 });
    const child = spawn(
      exe,
      [
        '--headless',
        '--path',
        join(import.meta.dirname, '../godot'),
        ...(eight ? ['--max-fps', '30'] : []),
        '--script',
        eight ? 'res://tests/network_eight.gd' : session ? 'res://tests/network_session.gd' : 'res://tests/network_client.gd',
        '--',
        service.url,
        role,
        code || '-',
        home,
      ],
      {
        stdio: ['ignore', 'pipe', 'pipe'],
        timeout: 40000,
        env: {
          ...process.env,
          HOME: home,
          APPDATA: home,
          XDG_CONFIG_HOME: home,
          XDG_DATA_HOME: home,
          XDG_CACHE_HOME: home,
          GODOT_SILENCE_ROOT_WARNING: '1',
        },
      },
    );
    children.add(child);
    let passed = false;
    let error = '';
    child.on('error', fail);
    child.on('close', (status) => {
      children.delete(child);
      if (status || !passed || error) fail(new Error(role + ' failed (' + status + '): ' + error));
      else ok();
    });
    child.stderr.on('data', (data) => {
      error += data;
      process.stderr.write(data);
    });
    createInterface({ input: child.stdout }).on('line', (line) => {
      console.log(role, line);
      if (eight && line === 'AUTH_READY' && ++waiting === 7) writeFileSync(join(dataDir, 'release'), 'go');
      if (line.startsWith('ROOM ')) onCode(line.slice(5).trim());
      if (line === 'DROP' && role === 'host') shutdown = service.close();
      if (line === 'PASS ' + role) passed = true;
    });
  });
}
try {
  const guest = Promise.withResolvers();
  const host = launch('host', '', (code) => {
    if (eight) guest.resolve(Promise.all(Array.from({ length: 7 }, (_, i) => launch('guest' + (i + 1), code))));
    else guest.resolve(launch('guest', code));
  });
  await Promise.all([host, guest.promise]);
} finally {
  for (const child of children) child.kill();
  await (shutdown || service.close());
  rmSync(dataDir, { recursive: true, force: true });
}

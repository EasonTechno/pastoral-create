// A single local Godot child owns all farm simulations. It cannot authenticate
// public clients or select files. The broker supplies only validated commands.
import { spawn } from 'node:child_process';
import { randomBytes } from 'node:crypto';
import { mkdirSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { WebSocket, WebSocketServer } from './vendor/ws/wrapper.mjs';

export async function startKeeper({ game, project, dataDir, snapshot, offline }) {
  const home = join(resolve(dataDir), 'worker');
  mkdirSync(home, { recursive: true, mode: 0o700 });
  const token = randomBytes(32).toString('hex');
  let socket, child, ending = false, lost = false, serial = 0, committed = false;
  const requests = new Map();
  const ready = Promise.withResolvers(), done = Promise.withResolvers();
  const link = new WebSocketServer({
    host: '127.0.0.1', port: 0, perMessageDeflate: false, maxPayload: 3 * 1024 * 1024,
    verifyClient: ({ origin, req }) => !socket && !origin && req.headers.authorization === 'Bearer ' + token,
  });
  const stop = () => {
    if (lost) return;
    lost = true;
    clearTimeout(starting);
    clearInterval(heartbeat);
    link.close();
    socket?.terminate();
    if (child && child.exitCode === null) child.kill();
    for (const job of requests.values()) job.finish(false);
    ready.reject(new Error('常驻农庄未启动，请检查 VALLEY_GAME 与游戏版本'));
    if (!ending) offline();
    else if (!committed) console.error('停服时未能完成所有常驻农庄的最终存档，请检查数据目录');
    done.resolve();
  };
  let alive = true;
  const heartbeat = setInterval(() => {
    if (!socket || ending || socket.readyState !== WebSocket.OPEN) return;
    if (!alive) return stop();
    alive = false;
    socket.ping();
  }, 15000);
  const starting = setTimeout(stop, 30000);
  link.on('error', stop);
  link.on('connection', (ws) => {
    socket = ws;
    clearTimeout(starting);
    ws.on('close', stop);
    ws.on('error', stop);
    ws.on('pong', () => { alive = true; });
    ws.on('message', (raw) => {
      try {
        const message = JSON.parse(raw);
        if (ending && message.t === 'stopped') {
          committed = true;
          return ws.close();
        }
        const job = requests.get(message.request);
        if (job && job.code !== message.code) return stop();
        const ok = snapshot(message, ending);
        job?.finish(ok);
      } catch (error) {
        console.error('常驻农庄通信失败', error.message);
        stop();
      }
    });
    ready.resolve();
  });
  link.once('listening', () => {
    const args = ['--headless', '--max-fps', '20'];
    if (project) args.push('--path', resolve(project));
    args.push('--', '--valley-keeper');
    child = spawn(resolve(game), args, {
      stdio: ['ignore', 'inherit', 'inherit'],
      detached: process.platform !== 'win32',
      env: {
        ...process.env, HOME: home, APPDATA: home, XDG_CONFIG_HOME: home, XDG_DATA_HOME: home,
        XDG_CACHE_HOME: home, GODOT_SILENCE_ROOT_WARNING: '1',
        VALLEY_KEEPER_TOKEN: token, VALLEY_KEEPER_URL: 'ws://127.0.0.1:' + link.address().port,
      },
    });
    child.on('error', stop);
    child.on('exit', stop);
  });
  await ready.promise;
  function send(packet) {
    if (lost || ending || socket.readyState !== WebSocket.OPEN || socket.bufferedAmount > 4 * 1024 * 1024) return false;
    socket.send(JSON.stringify(packet));
    return true;
  }
  function request(packet) {
    const request = ++serial;
    if (!send({ ...packet, request })) return Promise.resolve(false);
    return new Promise((resolve) => {
      const timer = setTimeout(stop, 20000);
      requests.set(request, {
        code: packet.code,
        finish(ok) {
          clearTimeout(timer);
          requests.delete(request);
          resolve(ok);
        },
      });
    });
  }
  return {
    send, request, get available() { return !lost && !ending; },
    close() {
      if (!lost && !ending) {
        if (socket.readyState === WebSocket.OPEN) socket.send(JSON.stringify({ t: 'stop' }));
        ending = true;
        setTimeout(stop, 15000).unref();
      }
      return done.promise;
    },
  };
}

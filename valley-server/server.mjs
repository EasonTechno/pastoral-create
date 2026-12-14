// Native game service. Run one process per data directory.
import { createServer as httpServer } from 'node:http';
import { createServer as httpsServer } from 'node:https';
import { createHash, randomBytes, randomInt, scrypt, timingSafeEqual } from 'node:crypto';
import { mkdirSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';
import { gunzipSync } from 'node:zlib';
import { WebSocket, WebSocketServer } from './vendor/ws/wrapper.mjs';

const MiB = 1024 * 1024;
const ROOM_CAPACITY = 8;
const GAME_OPS = new Set([
  'act', 'place', 'cast', 'field', 'clock', 'automata', 'airship', 'exhibit', 'district', 'tram', 'apiary', 'theatre', 'voyage', 'parcel', 'guild', 'kitchen', 'expedition',
  'trade',
  'feed',
  'craft',
  'breed',
  'claim',
  'eat',
  'water',
  'research',
  'sell',
  'take',
  'turn',
  'recipe',
  'talk',
  'gift',
  'fish',
  'upgrade',
  'buy',
  'sleep',
  'travel',
  'track',
  'pet',
  'dismantle',
]);
const derive = promisify(scrypt);
const object = (x) => !!x && typeof x === 'object' && !Array.isArray(x);
const number = (x, max) => Number.isFinite(x) && Math.abs(x) <= max;
const visible = (s, max) =>
  typeof s === 'string' &&
  s.length <= max * 2 &&
  !/[\p{Cc}\p{Cs}\p{Cf}\p{Zl}\p{Zp}]/u.test(s) &&
  [...s].length <= max;
const now = () => Math.floor(Date.now() / 1000);
const fileId = (name) => createHash('sha256').update(name.toLowerCase()).digest('hex');
const failure = '请求无效';
class Invalid extends Error {}
function check(value, reason = failure) {
  if (!value) throw new Invalid(reason);
}
function read(file) {
  try {
    return JSON.parse(readFileSync(file, 'utf8'));
  } catch (e) {
    if (e.code === 'ENOENT') return null;
    throw e;
  }
}
// The revision check and atomic replace run in one event-loop turn.
function replace(file, value) {
  const temp = file + '.' + randomBytes(12).toString('hex') + '.tmp';
  try {
    writeFileSync(temp, JSON.stringify(value), { flag: 'wx', mode: 0o600, flush: true });
    renameSync(temp, file);
  } finally {
    rmSync(temp, { force: true });
  }
}
function metadata(slot, row) {
  return { slot, rev: row?.rev || 0, updated: row?.updated || 0, summary: row?.summary || '' };
}
function slotFile(user, slot) {
  check(Number.isInteger(slot) && slot >= 1 && slot <= 3, '请选择 1 至 3 号存档');
  return user.base + '.' + slot + '.json';
}
function slots(user) {
  return [1, 2, 3].map((i) => metadata(i, read(slotFile(user, i))));
}
function validTree(value, depth = 0) {
  if (depth > 48) return false;
  if (typeof value === 'number') return Number.isFinite(value);
  if (typeof value === 'string') return !/[\u0000\p{Cs}]/u.test(value);
  if (Array.isArray(value)) return value.every((x) => validTree(x, depth + 1));
  if (!object(value)) return true;
  return Object.entries(value).every(([k, v]) => validTree(k, depth + 1) && validTree(v, depth + 1));
}
// Only validated compressed JSON travels between players. Account data is separate.
function stateBlob(value) {
  const error = '农场数据无效或超过 2 MiB';
  check(
    typeof value === 'string' &&
      value.length <= 3 * MiB &&
      /^[A-Za-z0-9+/]+={0,2}$/.test(value) &&
      value.length % 4 === 0,
    error,
  );
  try {
    const data = gunzipSync(Buffer.from(value, 'base64'), { maxOutputLength: 2 * MiB });
    const state = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(data));
    check(object(state) && Object.keys(state).length && validTree(state), error);
    return value;
  } catch {
    throw new Invalid(error);
  }
}
function command(input) {
  check(
    object(input) &&
      GAME_OPS.has(input.op) &&
      Array.isArray(input.args) &&
      input.args.length <= 8 &&
      input.args.every((v) => number(v, 1e9) || visible(v, 128)),
    '无效的农场操作',
  );
  return { op: input.op, args: input.args };
}
function pose(input) {
  const { x, z, yaw, look, planet = 0 } = input;
  check(
    number(x, 1e6) &&
      number(z, 1e6) &&
      number(yaw, 1e6) &&
      Number.isInteger(look) &&
      look >= 0 &&
      look <= 255 &&
      Number.isInteger(planet) &&
      planet >= 0 &&
      planet <= 65535,
    '无效的位置或外观',
  );
  return { x, z, yaw, look, planet };
}
function spend(buckets, name, perSecond, burst, cost = 1) {
  const time = Date.now();
  const row = buckets[name] ?? { time, tokens: burst };
  row.tokens = Math.min(burst, row.tokens + ((time - row.time) * perSecond) / 1000);
  row.time = time;
  buckets[name] = row;
  check(row.tokens >= cost, '操作过快，请稍后重试');
  row.tokens -= cost;
}

function send(user, data) {
  deliver(user, JSON.stringify(data));
}
function deliver(user, encoded) {
  const ws = user.ws;
  if (ws.readyState !== WebSocket.OPEN) return;
  if (ws.bufferedAmount > 5 * MiB) return ws.terminate();
  ws.send(encoded);
}
function broadcast(room, data, except = null) {
  // Avoid encoding the same compressed snapshot up to seven times per update.
  const encoded = JSON.stringify(data);
  for (const member of room.members) if (member !== except) deliver(member, encoded);
}
function roster(room) {
  return Object.fromEntries([...room.members].map((user) => [user.name, user.pose]));
}
function enter(user, room) {
  user.room = room;
  user.pose = { x: 0, z: 0, yaw: 0, look: 0, planet: 0 };
  room.members.add(user);
  const peers = roster(room);
  const host = room.host === user;
  send(user, {
    t: 'room',
    code: room.code,
    host,
    hostName: room.host.name,
    peers,
    blob: host ? undefined : room.blob,
  });
  broadcast(room, { t: 'peers', peers }, user);
}
function leave(rooms, user, reason) {
  const room = user.room;
  if (!room) return;
  user.room = null;
  room.members.delete(user);
  send(user, { t: 'left', reason });
  if (user === room.host) {
    rooms.delete(room.code);
    for (const member of room.members) {
      member.room = null;
      send(member, { t: 'left', reason: '房主已离开，房间已关闭' });
    }
    room.members.clear();
  } else broadcast(room, { t: 'peers', peers: roster(room) });
}
function roomCode() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  return Array.from({ length: 6 }, () => alphabet[randomInt(alphabet.length)]).join('');
}

export async function start({
  host = '127.0.0.1',
  port = 8787,
  dataDir = join(import.meta.dirname, 'data'),
  tls = null,
  registration = true,
  maxConnections = 128,
} = {}) {
  mkdirSync(dataDir, { recursive: true, mode: 0o700 });
  const rooms = new Map(),
    users = new Set(),
    authLimits = new Map();
  const dummy = randomBytes(16).toString('hex');
  // Keep the original four memory-intensive scrypt slots. A whole room
  // can arrive together without forcing the last players to reconnect.
  const loginQueue = [];
  let deriving = 0;
  async function login(user, p) {
    check(!user.name && !user.busy && p.v === 1, '请检查客户端与服务器版本');
    check(typeof p.username === 'string' && typeof p.password === 'string');
    const name = p.username.trim().normalize('NFKC');
    check(
      /^[\p{Script=Han}A-Za-z0-9_-]{2,16}$/u.test(name),
      '账号需为 2 至 16 个汉字、字母、数字、下划线或短横线',
    );
    check(
      p.password.length <= 256 &&
        [...p.password].length >= 8 &&
        [...p.password].length <= 128 &&
        !/[\u0000\p{Cs}]/u.test(p.password),
      '密码长度须为 8 至 128 个字符',
    );
    check(!p.register || registration, '服务器已关闭新用户注册');
    check(loginQueue.length < 8, '登录繁忙，请稍后重试');
    let limit = authLimits.get(user.ip);
    if (!limit || limit.until <= Date.now()) {
      check(authLimits.size < 4096 || limit, '登录繁忙，请稍后重试');
      limit = { until: Date.now() + 60000, count: 0 };
      authLimits.set(user.ip, limit);
    }
    check(++limit.count <= 40, '登录次数过多，请稍后重试');
    user.busy = true;
    if (deriving < 4) deriving++;
    else await new Promise((resume) => loginQueue.push(resume));
    try {
      if (user.ws.readyState !== WebSocket.OPEN) return;
      const base = join(dataDir, fileId(name));
      const file = base + '.account.json';
      let account = read(file);
      const salt = p.register ? randomBytes(16).toString('hex') : account?.salt || dummy;
      const hash = await derive(p.password, salt, 32, { N: 32768, r: 8, p: 1, maxmem: 64 * MiB });
      if (user.ws.readyState !== WebSocket.OPEN) return;
      if (p.register) {
        check(!read(file), '账号已存在，请直接登录');
        account = { name, salt, hash: hash.toString('hex') };
        replace(file, account);
      } else {
        check(account && timingSafeEqual(hash, Buffer.from(account.hash, 'hex')), '账号或密码错误');
      }
      user.base = base;
      const list = slots(user);
      user.name = account.name;
      send(user, { t: 'welcome', username: user.name, slots: list });
    } finally {
      user.busy = false;
      const next = loginQueue.shift();
      if (next) next(); // Transfer the occupied slot directly to the next waiter.
      else deriving--;
    }
  }
  function handle(user, p) {
    const b = user.buckets;
    if (p.t === 'ping') return send(user, { t: 'pong' });
    if (p.t === 'auth') return login(user, p);
    check(user.name, '请先登录');
    const room = user.room;
    switch (p.t) {
      case 'slots':
        spend(b, 'cloud', 1, 5);
        return send(user, { t: 'slots', slots: slots(user) });
      case 'load':
      case 'save': {
        spend(b, 'cloud', 1, 5);
        check(!room || room.host === user, '访客不能在房间内操作云存档');
        const file = slotFile(user, p.slot);
        const row = read(file);
        if (p.t === 'load') {
          check(row, '这个存档位是空的');
          return send(user, { t: 'loaded', slot: p.slot, ...row });
        }
        check(p.rev === (row?.rev || 0), '云存档版本冲突，未覆盖。请刷新后重新读取或换一个存档位');
        check(visible(p.summary, 96), '存档说明过长');
        const next = { rev: p.rev + 1, updated: now(), summary: p.summary, blob: stateBlob(p.blob) };
        replace(file, next);
        return send(user, { t: 'saved', ...metadata(p.slot, next) });
      }
      case 'create':
      case 'join': {
        spend(b, 'join', 0.5, 6);
        check(!room, '请先退出当前房间');
        if (p.t === 'create') {
          let code;
          do {
            code = roomCode();
          } while (rooms.has(code));
          const farm = { code, host: user, members: new Set(), blocked: new Set(), blob: stateBlob(p.blob) };
          rooms.set(code, farm);
          return enter(user, farm);
        }
        const target = rooms.get(p.code);
        check(target && !target.blocked.has(user.name), '房间不存在或无法加入');
        check(target.members.size < ROOM_CAPACITY, '房间已满');
        check(![...target.members].some((m) => m.name === user.name), '本账号已在房间内');
        return enter(user, target);
      }
    }
    check(room, '请先加入房间');
    switch (p.t) {
      case 'leave':
        return leave(rooms, user, '已离开房间');
      case 'kick': {
        check(room.host === user, '仅房主可移出玩家');
        const guest = [...room.members].find((u) => u.name === p.who);
        check(guest && guest !== user, '找不到该访客');
        room.blocked.add(guest.name);
        return leave(rooms, guest, '你已被房主移出房间');
      }
      case 'move':
        spend(b, 'move', 20, 30);
        user.pose = pose(p);
        return broadcast(room, { t: 'move', who: user.name, pose: user.pose }, user);
      case 'chat': {
        spend(b, 'chat', 1, 5);
        check(visible(p.message, 160) && p.message.trim(), '聊天限 1 至 160 个可见字符');
        return broadcast(room, { t: 'chat', who: user.name, message: p.message.trim() });
      }
      case 'action':
        spend(b, 'action', 8, 12);
        check(room.host !== user, '房主请在本机操作');
        return send(room.host, { t: 'action', who: user.name, command: command(p.command) });
      case 'state':
        check(room.host === user, '仅房主可同步农场');
        spend(b, 'state', 5, 8);
        room.blob = stateBlob(p.blob);
        return broadcast(room, { t: 'state', blob: room.blob }, user);
      default:
        throw new Invalid(failure);
    }
  }
  const health = (req, res) => {
    if (req.method === 'GET' && req.url === '/healthz') res.writeHead(200).end('ok\n');
    else res.writeHead(404).end();
  };
  const server = tls ? httpsServer(tls, health) : httpServer(health);
  const wss = new WebSocketServer({
    server,
    maxPayload: 3 * MiB,
    perMessageDeflate: false,
    verifyClient: ({ origin, req }) =>
      !origin && ['/', '/ws'].includes(req.url) && users.size < maxConnections,
  });
  wss.on('connection', (ws, req) => {
    const user = { ws, ip: req.socket.remoteAddress, buckets: {}, alive: true, since: Date.now() };
    users.add(user);
    ws.on('pong', () => {
      user.alive = true;
    });
    ws.on('error', () => ws.terminate());
    ws.on('close', () => {
      users.delete(user);
      leave(rooms, user, '连接已断开');
    });
    ws.on('message', async (raw, binary) => {
      let op = '';
      try {
        if (binary || (!user.name && raw.length > 4096)) return ws.close(1008, 'invalid packet');
        spend(user.buckets, 'packets', 45, 90);
        spend(user.buckets, 'bytes', 2 * MiB, 6 * MiB, raw.length);
        let p;
        try {
          p = JSON.parse(raw.toString());
        } catch {
          throw new Invalid('数据格式错误');
        }
        check(object(p) && typeof p.t === 'string' && p.t.length <= 16);
        op = p.t;
        await handle(user, p);
      } catch (e) {
        if (!(e instanceof Invalid)) console.error('Service failure:', e.code || e.name);
        try {
          spend(user.buckets, 'errors', 2, 10);
        } catch {
          return ws.close(1008, 'too many errors');
        }
        send(user, { t: 'error', op, message: e instanceof Invalid ? e.message : '服务器暂时不可用' });
      }
    });
  });
  const sweep = setInterval(() => {
    for (const [ip, limit] of authLimits) if (limit.until <= Date.now()) authLimits.delete(ip);
    for (const u of users) {
      if (!u.alive || (!u.name && Date.now() - u.since > 15000)) {
        u.ws.terminate();
        continue;
      }
      u.alive = false;
      u.ws.ping();
    }
  }, 10000);
  sweep.unref();
  server.on('close', () => clearInterval(sweep));
  await new Promise((ok, fail) => {
    server.once('error', fail);
    server.listen(port, host, () => {
      server.off('error', fail);
      ok();
    });
  });
  return {
    url:
      (tls ? 'wss://' : 'ws://') +
      (host.includes(':') ? '[' + host + ']' : host) +
      ':' +
      server.address().port,
    close() {
      for (const u of users) u.ws.terminate();
      wss.close();
      return new Promise((done) => server.close(done));
    },
  };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const env = process.env;
  const tls =
    env.VALLEY_CERT || env.VALLEY_KEY
      ? { cert: readFileSync(env.VALLEY_CERT), key: readFileSync(env.VALLEY_KEY) }
      : null;
  const service = await start({
    host: env.VALLEY_HOST || '127.0.0.1',
    port: Number(env.VALLEY_PORT || 8787),
    dataDir: env.VALLEY_DATA || undefined,
    tls,
    registration: env.VALLEY_REGISTER !== '0',
  });
  console.log('星穗谷联机服务 ' + service.url);
  if (!tls) console.log('当前为明文连接，仅限可信网络测试。公网请使用 WSS。');
  process.once('SIGINT', () => service.close());
  process.once('SIGTERM', () => service.close());
}

// Native game service. Run one process per data directory.
import { createServer as httpServer } from 'node:http';
import { createServer as httpsServer } from 'node:https';
import { createHash, randomBytes, randomInt, scrypt, timingSafeEqual } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, readdirSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';
import { gunzipSync } from 'node:zlib';
import { startKeeper } from './keeper.mjs';
import { WebSocket, WebSocketServer } from './vendor/ws/wrapper.mjs';

const MiB = 1024 * 1024;
const ROOM_CAPACITY = 8;
const GAME_OPS = new Set([
  'act', 'place', 'cast', 'field', 'clock', 'automata', 'airship', 'exhibit', 'district', 'tram', 'apiary', 'theatre', 'voyage', 'parcel', 'guild', 'kitchen', 'expedition',
  'garden', 'decor', 'fauna', 'social', 'galley', 'routes',
  'works', 'cosmos', 'seasons', 'neighbors', 'chronicle', 'program',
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
  const error = '农场数据无效或过大（原档 16 MiB，压缩后 2 MiB）';
  check(
    typeof value === 'string' &&
      value.length <= 3 * MiB &&
      /^[A-Za-z0-9+/]+={0,2}$/.test(value) &&
      value.length % 4 === 0,
    error,
  );
  try {
    const packed = Buffer.from(value, 'base64');
    check(packed.length <= 2 * MiB, error);
    const data = gunzipSync(packed, { maxOutputLength: 16 * MiB });
    const state = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(data));
    check(object(state) && Object.keys(state).length && validTree(state), error);
    return value;
  } catch {
    throw new Invalid(error);
  }
}
function command(input, owner = false) {
  check(
    object(input) &&
      GAME_OPS.has(input.op) &&
      Array.isArray(input.args) &&
      input.args.length <= 8 &&
      input.args.every((v, i) => number(v, 1e9) ||
        visible(v, owner && input.op === 'clock' && input.args[0] === 'import' && i === 1 ? 400 : 128)),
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
  user.pose = { x: 0, z: room.persistent ? 1 : 0, yaw: 0, look: 0, planet: room.planet || 0 };
  room.members.add(user);
  const peers = roster(room);
  const host = room.host === user;
  send(user, {
    t: 'room',
    code: room.code,
    host,
    hostName: room.host.name,
    ...(room.persistent ? room.session(user) : {}),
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
  if (room.persistent) room.depart(user, reason);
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
  game = null,
  project = null,
  maxWorlds = 16,
} = {}) {
  mkdirSync(dataDir, { recursive: true, mode: 0o700 });
  const rooms = new Map(),
    users = new Set(),
    authLimits = new Map();
  // Persistent rooms have an owner account but no client host. The server
  // alone writes these snapshots, independently of the three cloud slots.
  const owned = new Map(), tickets = new Map();
  const worldDir = join(dataDir, 'worlds');
  const worldFile = (code) => join(worldDir, code + '.json');
  const isOwner = (room, user) => room.persistent && room.host.name === user.name;
  const accessModes = ['edit', 'view', 'closed'];
  let keeper;
  function details(room, user) {
    return {
      code: room.code, title: room.title, owner: room.host.name, access: room.access,
      summary: room.summary, online: room.members.size, updated: room.saved,
      blocked: isOwner(room, user) ? [...room.blocked] : undefined,
    };
  }
  function lobby(user) {
    const farm = owned.get(user.name);
    return {
      keeper: !!keeper?.available,
      world: farm?.ready ? details(farm, user) : null,
    };
  }
  function persist(room) {
    const saved = Date.now();
    replace(worldFile(room.code), {
      format: 1, code: room.code, title: room.title, owner: room.host.name, access: room.access,
      blocked: [...room.blocked], saved, blob: room.blob,
    });
    room.saved = saved;
  }
  function world(row) {
    const room = {
      code: row.code, title: row.title, host: { name: row.owner }, persistent: true,
      access: row.access, members: new Set(), blocked: new Set(row.blocked), ready: false,
      session(user) {
        const ticket = randomBytes(32).toString('hex');
        tickets.set(ticket, { user, room, expires: Infinity });
        user.ticket = ticket;
        if (room.members.size === 1) keeper.send({ t: 'active', code: room.code, value: true });
        return { ticket, persistent: true, world: details(room, user) };
      },
      depart(user, reason) {
        const record = tickets.get(user.ticket);
        if (record && reason === '连接已断开') record.expires = Date.now() + 60000;
        else tickets.delete(user.ticket);
        user.ticket = null;
        if (!room.members.size) keeper.send({ t: 'active', code: room.code, value: false });
      },
    };
    rooms.set(row.code, room);
    owned.set(row.owner, room);
    return room;
  }
  function unavailable(room) {
    room.ready = false;
    for (const user of room.members) leave(rooms, user, '常驻农庄已暂停，请联系服务器管理员');
  }
  function snapshot(packet, ending) {
    const room = rooms.get(packet.code);
    if (!room?.persistent) return false;
    if (packet.t === 'fault') {
      unavailable(room);
      return false;
    }
    check(packet.t === 'snapshot');
    room.blob = stateBlob(packet.blob);
    room.summary = packet.summary;
    room.planet = packet.planet;
    const changed = Object.keys(packet.replies).length > 0;
    // Never acknowledge an action before its canonical state is on disk.
    if (!room.ready || ending || changed || Date.now() - room.saved >= 9800) persist(room);
    room.ready = true;
    if (room.members.size && !ending && (changed || !packet.request))
      broadcast(room, { t: 'state', blob: room.blob, replies: packet.replies });
    return true;
  }
  async function install(row) {
    const room = world(row);
    if (await keeper.request({ ...row, t: 'open' })) return room;
    rooms.delete(row.code);
    owned.delete(row.owner);
    throw new Invalid('无法载入常驻农庄，请检查扩展包或服务版本');
  }
  if (game) {
    mkdirSync(worldDir, { recursive: true, mode: 0o700 });
    check(Number.isInteger(maxWorlds) && maxWorlds >= 1 && maxWorlds <= 128, '常驻农庄数量上限必须为 1 至 128');
    keeper = await startKeeper({
      game, project, dataDir, snapshot,
      offline() {
        for (const room of owned.values()) unavailable(room);
        console.error('常驻农庄进程已停止，请检查日志并重启服务');
      },
    });
    try {
      for (const file of readdirSync(worldDir).filter((v) => v.endsWith('.json'))) {
        const row = read(join(worldDir, file));
        check(row?.format === 1 && /^[A-Z2-9]{6}$/.test(row.code) && file === row.code + '.json' &&
          visible(row.owner, 16) && visible(row.title, 16) && Array.isArray(row.blocked) &&
          accessModes.includes(row.access) && !rooms.has(row.code) && !owned.has(row.owner) &&
          Number.isSafeInteger(row.saved), '常驻农庄存档异常，请检查 ' + file);
        stateBlob(row.blob);
        await install(row);
      }
    } catch (error) {
      await keeper.close();
      throw error;
    }
  }
  function checkAccess(room, user) {
    check(room && !room.blocked.has(user.name), '房间不存在或无法加入');
    if (room.persistent) {
      check(room.ready && keeper?.available, '常驻农庄尚未就绪');
      check(isOwner(room, user) || room.access !== 'closed', '农庄主已暂停接待访客');
    }
  }
  async function arrive(user, room) {
    checkAccess(room, user);
    if (room.persistent) {
      check(await keeper.request({ t: 'read', code: room.code }), '常驻农庄暂时不可用');
      if (user.ws.readyState !== WebSocket.OPEN) return;
      checkAccess(room, user);
    }
    const members = [...room.members];
    check(!members.some((m) => m.name === user.name), '本账号已在房间内');
    check(room.members.size < ROOM_CAPACITY, '房间已满');
    if (room.persistent && !isOwner(room, user) && !members.some((m) => isOwner(room, m)))
      check(members.length < ROOM_CAPACITY - 1, '访客已满，最后一个席位留给农庄主');
    enter(user, room);
  }
  async function enterWorld(user, p) {
    check(keeper?.available, '服务器未开启常驻农庄');
    check(!owned.has(user.name), '每个账号可拥有一座常驻农庄');
    check(owned.size < maxWorlds, '本服务器的常驻农庄名额已满');
    check(visible(p.title, 16) && p.title.trim(), '农庄名应为 1 至 16 个可见字符');
    const mods = p.mods ?? [];
    check(Array.isArray(mods) && mods.length <= 8 && validTree(mods) &&
      mods.every((mod) => object(mod) && Buffer.byteLength(JSON.stringify(mod)) <= 65536), '扩展包无效');
    let code;
    do { code = roomCode(); } while (rooms.has(code));
    const room = await install({
      code, title: p.title.trim(), owner: user.name, access: 'edit', blocked: [], mods,
    });
    if (user.ws.readyState === WebSocket.OPEN) enter(user, room);
  }
  // An in-memory, single-use bearer ticket covers short network interruptions.
  // Reconnecting never replays a command. No passwords or tickets reach disk.
  async function resume(user, p) {
    check(!user.name && !user.busy && p.v === 1);
    const ticket = tickets.get(p.ticket);
    check(ticket && ticket.expires > Date.now(), '重连已过期，请重新登录');
    tickets.delete(p.ticket);
    const old = ticket.user;
    user.busy = true;
    user.base = old.base;
    user.name = old.name;
    if (old.room === ticket.room) {
      leave(rooms, old, '已在新连接恢复农庄');
      old.ws.terminate();
    }
    try {
      send(user, { t: 'welcome', username: user.name, slots: slots(user), ...lobby(user) });
      await arrive(user, ticket.room);
    } finally {
      user.busy = false;
    }
  }
  function policy(room, change) {
    const original = { access: room.access, blocked: new Set(room.blocked) };
    try {
      change();
      persist(room);
    } catch (error) {
      Object.assign(room, original);
      throw error;
    }
    for (const member of room.members) {
      if (room.access === 'closed' && !isOwner(room, member))
        leave(rooms, member, '农庄主已暂停接待访客');
      else send(member, { t: 'rights', world: details(room, member) });
    }
  }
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
      send(user, { t: 'welcome', username: user.name, slots: list, ...lobby(user) });
    } finally {
      user.busy = false;
      const next = loginQueue.shift();
      if (next) next(); // Transfer the occupied slot directly to the next waiter.
      else deriving--;
    }
  }
  async function handle(user, p) {
    const b = user.buckets;
    if (p.t === 'ping') return send(user, { t: 'pong' });
    if (p.t === 'auth') return login(user, p);
    if (p.t === 'resume') return resume(user, p);
    check(!user.busy, '请等待上一个请求完成');
    check(user.name, '请先登录');
    const room = user.room;
    switch (p.t) {
      case 'worlds':
        spend(b, 'cloud', 1, 5);
        return send(user, { t: 'worlds', ...lobby(user) });
      case 'slots':
        spend(b, 'cloud', 1, 5);
        return send(user, { t: 'slots', slots: slots(user) });
      case 'load':
      case 'backup':
      case 'save': {
        spend(b, 'cloud', 1, 5);
        const backup = p.t === 'backup' ? owned.get(user.name) : null;
        if (p.t === 'backup') {
          check(!room && backup?.ready && backup.code === p.code, '请先离开房间，再备份自己的常驻农庄');
          user.busy = true;
          try {
            check(await keeper.request({ t: 'read', code: backup.code }), '常驻农庄暂时不可用');
          } finally {
            user.busy = false;
          }
        } else check(!room || room.host === user, '访客不能在房间内操作云存档');
        const file = slotFile(user, p.slot);
        const row = read(file);
        if (p.t === 'load') {
          check(row, '这个存档位是空的');
          return send(user, { t: 'loaded', slot: p.slot, ...row });
        }
        check(p.rev === (row?.rev || 0), '云存档版本冲突，未覆盖。请刷新后重新读取或换一个存档位');
        const summary = backup ? backup.summary : p.summary;
        check(visible(summary, 96), '存档说明过长');
        const next = { rev: p.rev + 1, updated: now(), summary, blob: backup ? backup.blob : stateBlob(p.blob) };
        replace(file, next);
        return send(user, { t: 'saved', ...metadata(p.slot, next) });
      }
      case 'settle':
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
        user.busy = true;
        return (p.t === 'settle' ? enterWorld(user, p) : arrive(user, rooms.get(p.code)))
          .finally(() => { user.busy = false; });
      }
    }
    check(room, '请先加入房间');
    switch (p.t) {
      case 'leave':
        return leave(rooms, user, '已离开房间');
      case 'rights':
        spend(b, 'policy', 1, 4);
        check(isOwner(room, user), '仅农庄主可更改权限');
        return policy(room, () => {
          if (p.allow !== undefined) check(room.blocked.delete(p.allow), '该玩家未被移出');
          else {
            check(accessModes.includes(p.access), '无效的访客权限');
            room.access = p.access;
          }
        });
      case 'kick': {
        check(room.host === user || isOwner(room, user), '仅房主可移出玩家');
        const guest = [...room.members].find((u) => u.name === p.who);
        check(guest && guest !== user, '找不到该访客');
        check(!room.persistent || room.blocked.size < 64, '移出名单已满，请先解除部分限制');
        if (room.persistent) policy(room, () => room.blocked.add(guest.name));
        else room.blocked.add(guest.name);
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
        if (room.persistent) {
          const owner = isOwner(room, user);
          check(owner || room.access === 'edit', '当前只可参观，无法更改农庄');
          const action = command(p.command, owner);
          check(owner || !['sleep', 'travel', 'program'].includes(action.op) &&
            !(action.op === 'clock' && action.args[0] === 'import'), '这项操作需要农庄主来安排');
          check(keeper.send({ t: 'action', code: room.code, who: user.name, peers: roster(room), command: action }),
            '常驻农庄暂时繁忙，请稍后重试');
          return;
        }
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
    for (const [key, ticket] of tickets) if (ticket.expires <= Date.now()) tickets.delete(key);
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
  try {
    await new Promise((ok, fail) => {
      server.once('error', fail);
      server.listen(port, host, () => {
        server.off('error', fail);
        ok();
      });
    });
  } catch (error) {
    clearInterval(sweep);
    wss.close();
    await keeper?.close();
    throw error;
  }
  return {
    url:
      (tls ? 'wss://' : 'ws://') +
      (host.includes(':') ? '[' + host + ']' : host) +
      ':' +
      server.address().port,
    close() {
      for (const u of users) u.ws.terminate();
      wss.close();
      return Promise.all([keeper?.close(), new Promise((done) => server.close(done))]);
    },
  };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const env = process.env;
  const bundled = join(import.meta.dirname, 'Pastoral-Create-6.1.0.' +
    (process.platform === 'win32' ? 'exe' : 'x86_64'));
  const game = env.VALLEY_GAME === '0' ? null :
    env.VALLEY_GAME || (['linux', 'win32'].includes(process.platform) && existsSync(bundled) ? bundled : null);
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
    game,
    project: env.VALLEY_PROJECT,
    maxWorlds: Number(env.VALLEY_WORLDS || 16),
  });
  let stopping = false;
  function shutdown() {
    if (stopping) return;
    stopping = true;
    service.close();
  }
  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
  console.log('星穗谷联机服务 ' + service.url);
  if (game) console.log('已启动独立常驻农庄 · 无人在线时仍会运行');
  else console.log('账号、云档和临时房间已启用。配置 VALLEY_GAME 可开启常驻农庄。');
  if (!tls) console.log('当前为明文连接，仅限可信网络测试。公网请使用 WSS。');
}

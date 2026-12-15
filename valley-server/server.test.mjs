import { test } from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { existsSync, mkdtempSync, readFileSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { gzipSync, gunzipSync } from 'node:zlib';
import WebSocket from './vendor/ws/wrapper.mjs';
import { start } from './server.mjs';

const pack = (obj) => gzipSync(JSON.stringify(obj)).toString('base64');
const unpack = (blob) => JSON.parse(gunzipSync(Buffer.from(blob, 'base64')));
const password = 'only-for-local-tests';
const farm = { v: 3, plots: { '1,2': { crop: 'wheat', growth: 0.25 } }, coins: 885 };
const blob = pack(farm);
const auth = (username, register = true) => ({ t: 'auth', username, register, password, v: 1 });

async function fixture(t, options = {}) {
  const dataDir = mkdtempSync(join(existsSync(tmpdir()) ? tmpdir() : import.meta.dirname, 'valley-test-'));
  const clients = [];
  const serve = (opt) => start({ port: 0, dataDir, ...opt });
  let service = await serve(options);
  t.after(async () => {
    for (const client of clients) client.ws.terminate();
    await service.close();
    rmSync(dataDir, { recursive: true, force: true });
  });
  async function connect() {
    const ws = new WebSocket(service.url);
    const queue = [];
    const waiters = [];
    ws.on('message', (raw) => {
      const p = JSON.parse(raw);
      if (waiters.length) waiters.shift()(p);
      else queue.push(p);
    });
    await once(ws, 'open');
    const send = (data) => ws.send(JSON.stringify(data));
    const next = async (type) => {
      const msg = queue.length
        ? queue.shift()
        : await new Promise((ok, fail) => {
            const timer = setTimeout(() => fail(new Error('timeout waiting for ' + type)), 4000);
            waiters.push((p) => {
              clearTimeout(timer);
              ok(p);
            });
          });
      if (type) assert.equal(msg.t, type, JSON.stringify(msg).slice(0, 200));
      return msg;
    };
    const request = (data, type) => {
      send(data);
      return next(type);
    };
    const client = { ws, next, send, request };
    clients.push(client);
    return client;
  }
  async function player(name, register = true) {
    const client = await connect();
    client.welcome = await client.request(auth(name, register), 'welcome');
    return client;
  }
  return {
    connect,
    player,
    dataDir,
    url: service.url,
    async restart(opts = {}) {
      await service.close();
      service = await serve(opts);
    },
  };
}

test('authentication, canonical names, private files and service restart', async (t) => {
  const f = await fixture(t);
  const p = await f.connect();
  await p.request({ t: 'create', blob }, 'error');
  await p.request({ ...auth('Mary'), v: 2 }, 'error');
  await p.request(auth('../bad'), 'error');
  await p.request({ ...auth('Mary'), password: 'short' }, 'error');
  const welcome = await p.request(auth('Mary'), 'welcome');
  assert.equal(welcome.username, 'Mary');
  assert.deepEqual(
    welcome.slots.map((x) => [x.slot, x.rev]),
    [
      [1, 0],
      [2, 0],
      [3, 0],
    ],
  );
  const p2 = await f.connect();
  await p2.request(auth('mArY'), 'error');
  await p2.request({ ...auth('Mary', false), password: 'other-password' }, 'error');
  assert.equal((await p2.request(auth('mary', false), 'welcome')).username, 'Mary');
  const account = readdirSync(f.dataDir).find((s) => s.endsWith('.account.json'));
  assert.ok(!readFileSync(join(f.dataDir, account), 'utf8').includes(password));
  assert.equal((await fetch(f.url.replace('ws:', 'http:') + '/' + account)).status, 404);
  await f.restart({ registration: false });
  const returning = await f.player('MARY', false);
  assert.equal(returning.welcome.username, 'Mary');
  await (await f.connect()).request(auth('禁止注册'), 'error');
});

test('simultaneous registrations cannot replace an account', async (t) => {
  const f = await fixture(t);
  const a = await f.connect(),
    b = await f.connect();
  const result = await Promise.all([a.request(auth('田园')), b.request(auth('田园'))]);
  assert.deepEqual(result.map((p) => p.t).sort(), ['error', 'welcome']);
});

test('cloud slot isolation, optimistic concurrency, recovery and independent raw/wire limits', async (t) => {
  const f = await fixture(t);
  const a = await f.player('农夫');
  const b = await f.player('农夫', false);
  const other = await f.player('访客');
  const save = { t: 'save', slot: 2, rev: 0, summary: '第 3 天', blob };
  await a.request({ ...save, slot: 0 }, 'error');
  await b.request({ ...save, slot: 4 }, 'error');
  await a.request({ ...save, blob: 'xxxx' }, 'error');
  await b.request({ ...save, blob: pack({ note: 'x'.repeat(16 * 1024 * 1024) }) }, 'error');
  const results = await Promise.all([a.request(save), b.request(save)]);
  assert.deepEqual(results.map((p) => p.t).sort(), ['error', 'saved']);
  assert.match(results.find((p) => p.t === 'error').message, /冲突/);
  const slots = (await b.request({ t: 'slots' }, 'slots')).slots;
  assert.deepEqual(
    slots.map((x) => x.rev),
    [0, 1, 0],
  );
  assert.equal(slots[1].summary, save.summary);
  assert.ok(slots[1].updated > 0);
  await other.request({ t: 'load', slot: 2 }, 'error');
  // A full set of mixed warehouses can reach 4.8 MB after a JSON round trip.
  const large = { ...farm, coins: 900, note: '谷'.repeat(1600000) };
  assert.equal((await a.request({ ...save, rev: 1, blob: pack(large) }, 'saved')).rev, 2);
  await f.restart();
  const again = await f.player('农夫', false);
  assert.deepEqual(
    again.welcome.slots.map((s) => s.rev),
    [0, 2, 0],
  );
  assert.deepEqual(unpack((await again.request({ t: 'load', slot: 2 }, 'loaded')).blob), large);
});

test('private rooms, identity, guest restrictions, snapshots, kick, abrupt host loss', async (t) => {
  const f = await fixture(t);
  const host = await f.player('星星');
  const guest = await f.player('小白');
  const third = await f.player('阿蓝');
  const fourth = await f.player('小黄');
  const fifth = await f.player('小紫');
  const room = await host.request({ t: 'create', blob }, 'room');
  const joinRoom = { t: 'join', code: room.code };
  assert.match(room.code, /^[A-Z2-9]{6}$/);
  await guest.request({ t: 'join', code: '?' }, 'error');
  const visit = await guest.request(joinRoom, 'room');
  assert.equal(visit.host, false);
  assert.deepEqual(unpack(visit.blob), farm);
  assert.ok((await host.next('peers')).peers['小白']);
  for (const packet of [
    { t: 'state', blob },
    { t: 'kick', who: '星星' },
    { t: 'save', slot: 1, rev: 0, summary: 'x', blob },
    { t: 'action', command: { op: 'unknown', args: [] } },
    { t: 'action', command: { op: 'act', args: [{}] } },
    { t: 'action', command: { op: 'act', args: ['x'.repeat(129)] } },
    { t: 'action', command: { op: 'act', args: Array(9).fill(1) } },
  ])
    await guest.request(packet, 'error');
  guest.send({ t: 'chat', who: '星星', message: '   你好  ' });
  const chat = { t: 'chat', who: '小白', message: '你好' };
  assert.deepEqual(await host.next('chat'), chat);
  assert.deepEqual(await guest.next('chat'), chat);
  const pose = { x: 1.25, z: -2.625, yaw: -1.5, look: 6, planet: 1 };
  guest.send({ t: 'move', who: '星星', ...pose });
  assert.deepEqual(await host.next('move'), { t: 'move', who: '小白', pose });
  const command = { op: 'act', args: [1, 2, 'hoe', 'wheat', 0] };
  guest.send({ t: 'action', who: '星星', command: { ...command, hidden: 1 } });
  assert.deepEqual(await host.next('action'), { t: 'action', who: '小白', command });
  const latest = { ...farm, coins: 300 };
  host.send({ t: 'state', blob: pack(latest) });
  assert.deepEqual(unpack((await guest.next('state')).blob), latest);
  const snapshot = await third.request(joinRoom, 'room');
  assert.deepEqual(unpack(snapshot.blob), latest);
  assert.deepEqual(snapshot.peers['小白'], pose);
  for (const member of [host, guest]) await member.next('peers');
  await fourth.request(joinRoom, 'room');
  for (const member of [host, guest, third]) await member.next('peers');
  host.send({ t: 'kick', who: '小白' });
  assert.match((await guest.next('left')).reason, /移出/);
  for (const member of [host, third, fourth]) await member.next('peers');
  await guest.request(joinRoom, 'error');
  fourth.ws.terminate();
  for (const member of [host, third]) {
    assert.deepEqual(Object.keys((await member.next('peers')).peers), ['星星', '阿蓝']);
  }
  host.ws.terminate();
  assert.match((await third.next('left')).reason, /关闭/);
  await fifth.request(joinRoom, 'error');
  await third.request({ t: 'create', blob }, 'room');
  await third.request({ t: 'leave' }, 'left');
});

test('a full room can register and sign back in together', async (t) => {
  const f = await fixture(t);
  const names = Array.from({ length: 8 }, (_, i) => '同车旅客' + i);
  for (const register of [true, false]) {
    const group = await Promise.all(names.map(() => f.connect()));
    const replies = await Promise.all(group.map((c, i) => c.request(auth(names[i], register), 'welcome')));
    assert.deepEqual(replies.map((p) => p.username), names);
    for (const c of group) c.ws.close();
  }
});

test('eight builders share one room, replace a visitor and leave with the host', async (t) => {
  const f = await fixture(t);
  const host = await f.player('发明家');
  const { code } = await host.request({ t: 'create', blob }, 'room');
  const join = { t: 'join', code };
  const members = [host];
  async function add(visitor, expectedBlob) {
    const room = await visitor.request(join, 'room');
    assert.equal(room.host, false);
    assert.equal(room.blob, expectedBlob);
    const expected = [...members, visitor].map((m) => m.welcome.username);
    assert.deepEqual(Object.keys(room.peers), expected);
    for (const m of members) assert.deepEqual((await m.next('peers')).peers, room.peers);
    members.push(visitor);
  }
  for (let i = 1; i <= 7; i++) await add(await f.player('技师' + i), blob);
  const ninth = await f.player('候补');
  assert.match((await ninth.request(join, 'error')).message, /房间已满/);

  // Commands arrive in any order across sockets. Verify each is delivered
  // once with the identity of the sending connection, not the supplied name.
  const expected = new Map();
  for (const [i, guest] of members.entries()) {
    if (!i) continue;
    const command = { op: 'clock', args: ['put', 'shaft', i, 3, 0, 0] };
    expected.set(guest.welcome.username, command);
    guest.send({ t: 'action', who: '发明家', command });
  }
  for (let i = 0; i < 7; i++) {
    const event = await host.next('action');
    assert.deepEqual(event.command, expected.get(event.who));
    assert.ok(expected.delete(event.who));
  }
  const latest = pack({ ...farm, clock: { rev: 1 } });
  host.send({ t: 'state', blob: latest });
  for (const guest of members.slice(1)) assert.equal((await guest.next('state')).blob, latest);
  const departed = members.pop();
  await departed.request({ t: 'leave' }, 'left');
  for (const m of members) assert.equal(Object.keys((await m.next('peers')).peers).length, 7);
  await add(ninth, latest);
  await host.request({ t: 'leave' }, 'left');
  for (const guest of members.slice(1)) assert.match((await guest.next('left')).reason, /关闭/);
  assert.match((await departed.request(join, 'error')).message, /房间不存在/);
});

test('6.0 guest actions reach the host in order and unknown operations stay out of the room', async (t) => {
  const f = await fixture(t);
  const host = await f.player('谷主');
  const guest = await f.player('春芽');
  const { code } = await host.request({ t: 'create', blob }, 'room');
  await guest.request({ t: 'join', code }, 'room');
  await host.next('peers');

  const commands = [
    { op: 'parcel', args: [0] },
    { op: 'apiary', args: ['cut', 'flower', 0, 6] },
    { op: 'theatre', args: ['choose', 'su', 1, 786] },
    { op: 'voyage', args: ['launch', '6', 0, 0] },
    { op: 'clock', args: ['put', 'water', 2, 3, 0, 0] },
    { op: 'district', args: ['build', 'station', 0, 0] },
    { op: 'tram', args: ['job', 'water', 0, 0, 1] },
    { op: 'exhibit', args: [0] },
    { op: 'automata', args: [1,1,6] },
    { op: 'airship', args: ['fit', '0d',0,6] },
    { op: 'works', args: ['play', '', 0, 0, 0, 0, 0, 0] },
    { op: 'cosmos', args: ['found', 0, 0, 0] },
    { op: 'seasons', args: ['water', '', '0/-3,0', 0, 0, 1] },
    { op: 'neighbors', args: ['talk', 'he', '', 0, 1] },
    { op: 'chronicle', args: ['fund', 0, 0, 1] },
    { op: 'program', args: ['toggle', 'river', '', 0] },
  ];
  // Use a valid payload so only the unrecognized operation can cause rejection.
  const rejected = await guest.request(
    { t: 'action', command: { op: 'voyages', args: commands[3].args } },
    'error',
  );
  assert.equal(rejected.op, 'action');
  assert.match(rejected.message, /无效的农场操作/);
  for (const command of commands) {
    if (command === commands[10]) await new Promise((resolve) => setTimeout(resolve, 800));
    guest.send({ t: 'action', who: '谷主', command });
    assert.deepEqual(await host.next('action'), { t: 'action', who: '春芽', command });
  }
  await host.request({ t: 'ping' }, 'pong');
  await guest.request({ t: 'ping' }, 'pong');
});

test('burst-limited guest operations and room isolation', async (t) => {
  const f = await fixture(t);
  const host = await f.player('主场');
  const guest = await f.player('客场');
  const unrelated = await f.player('另一个');
  await unrelated.request({ t: 'create', blob }, 'room');
  const room = await host.request({ t: 'create', blob }, 'room');
  await guest.request({ t: 'join', code: room.code }, 'room');
  await host.next('peers');
  for (let i = 0; i < 15; i++) guest.send({ t: 'action', command: { op: 'act', args: [i] } });
  assert.match((await guest.next('error')).message, /过快/);
  for (let i = 0; i < 12; i++) assert.equal((await host.next('action')).command.args[0], i);
  await unrelated.request({ t: 'ping' }, 'pong');
});

test('malformed packets and incompatible WebSocket clients are refused', async (t) => {
  const f = await fixture(t);
  const a = await f.connect();
  a.ws.send('{');
  await a.next('error');
  a.ws.send(Buffer.from('wrong'));
  assert.equal((await once(a.ws, 'close'))[0], 1008);
  for (const [url, opts] of [
    [f.url + '/other', {}],
    [f.url, { origin: 'https://example.invalid' }],
  ]) {
    const ws = new WebSocket(url, opts);
    const [err] = await once(ws, 'error');
    assert.match(err.message, /401/);
  }
});

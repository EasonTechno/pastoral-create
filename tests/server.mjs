import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, readdir, rm } from 'node:fs/promises';
import { once } from 'node:events';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createGameServer } from '../server/server.js';

const farmer = { username: '青禾_7', password: 'beetroot-123' };

async function fixture(t, publicOrigin = '') {
  const dataDir = await mkdtemp(join(tmpdir(), 'farm-')).catch(error => {
    if (error.code !== 'ENOENT') throw error;
    return mkdtemp(join(process.cwd(), 'farm-test-'));
  });
  let server, base;
  async function close() {
    if (!server?.listening) return;
    const closed = once(server, 'close');
    server.close();
    server.closeAllConnections?.();
    await closed;
  }
  t.after(async () => {
    await close();
    await rm(dataDir, { recursive: true, force: true });
  });
  async function start() {
    await close();
    server = await createGameServer({ dataDir, publicOrigin });
    server.listen(0, '127.0.0.1');
    await once(server, 'listening');
    base = 'http://127.0.0.1:' + server.address().port;
  }
  await start();
  const request = (path, options) => fetch(base + path, options);
  async function api(path, method = 'GET', value, cookie = '', origin = publicOrigin || base) {
    const response = await request('/api/' + path, {
      method, headers: { 'Content-Type': 'application/json', cookie, origin }, body: JSON.stringify(value),
    });
    assert.equal(response.headers.get('cache-control'), 'no-store');
    const header = response.headers.get('set-cookie') || '';
    return { status: response.status, body: await response.json(), cookie: header.split(';')[0], header };
  }
  return { start, request, api, dataDir };
}

test('static server limits access to game files', async t => {
  const { request } = await fixture(t);
  const script = await request('/src/sound.js?version=1');
  assert.equal(script.status, 200);
  assert.match(script.headers.get('content-type'), /^text\/javascript/);
  assert.match(await script.text(), /class Soundscape/);
  const vendor = await request('/vendor/three.module.min.js', { method: 'HEAD' });
  assert.equal(vendor.status, 200);
  assert.equal(await vendor.text(), '');
  for (const path of ['/package.json', '/server/server.js', '/server/data/key.save', '/.git/config',
    '/src/%2Fserver.js', '/tests/server.mjs', '/src/missing.js', '/vendor/']) {
    assert.equal((await request(path)).status, 404, path);
  }
  assert.equal((await request('/src/sound.js', { method: 'POST' })).status, 405);
});

test('credentials stay private, session cookies rotate and accounts survive restart', async t => {
  const { api, start, request, dataDir } = await fixture(t, 'https://farm.example');
  assert.deepEqual((await api('me')).body, { user: null });
  assert.equal((await api('saves/1')).status, 401);
  assert.equal((await api('register', 'POST', { ...farmer, username: '/' })).status, 400);
  assert.equal((await api('register', 'POST', { ...farmer, password: '1234' })).status, 400);
  assert.equal((await api('login', 'POST', farmer, '', 'https://elsewhere.example')).status, 403);
  assert.equal((await request('/api/login', { method: 'POST', body: '{}' })).status, 415);
  assert.equal((await request('/api/login', {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{',
  })).status, 400);

  const registered = await api('register', 'POST', farmer);
  const user = { user: { username: farmer.username } };
  assert.deepEqual(registered.body, user);
  assert.match(registered.header, /HttpOnly/);
  assert.match(registered.header, /SameSite=Strict/);
  assert.match(registered.header, /; Secure/);
  assert.deepEqual((await api('me', 'GET', undefined, registered.cookie)).body, user);
  const [file] = await readdir(dataDir);
  const stored = await readFile(join(dataDir, file), 'utf8');
  assert.equal(stored.includes(farmer.password), false);
  assert.equal(stored.includes(registered.cookie.split('=')[1]), false);
  assert.equal((await api('register', 'POST', farmer)).status, 409);
  assert.equal((await api('login', 'POST', { ...farmer, password: 'wrong_password' })).status, 401);

  const updated = await api('saves/1', 'PUT', { rev: 0, data: { farm: '风铃' } }, registered.cookie);
  assert.deepEqual(updated.body, { rev: 1, data: { farm: '风铃' } });
  await start();
  assert.equal((await api('saves/1', 'GET', undefined, registered.cookie)).status, 401);
  const login = await api('login', 'POST', farmer);
  assert.deepEqual(login.body, user);
  assert.notEqual(login.cookie, registered.cookie);
  assert.deepEqual((await api('saves/1', 'GET', undefined, login.cookie)).body, updated.body);
  const logout = await api('logout', 'POST', undefined, login.cookie);
  assert.match(logout.header, /Max-Age=0/);
  assert.equal((await api('saves/1', 'GET', undefined, login.cookie)).status, 401);
});

test('three separate slots require a current revision even for simultaneous or clearing writes', async t => {
  const { api } = await fixture(t);
  const { cookie } = await api('register', 'POST', farmer);
  const read = (slot, session = cookie) => api('saves/' + slot, 'GET', undefined, session);
  const put = (rev, data) => api('saves/2', 'PUT', { rev, data }, cookie);
  for (const slot of [1, 2, 3]) assert.deepEqual((await read(slot)).body, { rev: 0, data: null });
  for (const slot of [0, 4, '01', 'name']) assert.equal((await read(slot)).status, 404);
  assert.equal((await put(undefined, {})).status, 400);
  assert.equal((await put('0', {})).status, 400);
  assert.equal((await put(0, undefined)).status, 400);
  const pair = await Promise.all([put(0, { day: 1 }), put(0, { day: 2 })]);
  assert.deepEqual(pair.map(p => p.status).sort(), [200, 409]);
  assert.deepEqual(pair.find(p => p.status === 409).body, { error: 'conflict', rev: 1 });
  assert.deepEqual((await read(2)).body, pair.find(p => p.status === 200).body);
  const other = await api('register', 'POST', { ...farmer, username: '晴田' });
  assert.deepEqual((await read(2, other.cookie)).body, { rev: 0, data: null });
  assert.deepEqual((await put(1, null)).body, { rev: 2, data: null });
  assert.equal((await put(0, {})).status, 409);
  assert.deepEqual((await read(2)).body, { rev: 2, data: null });
  assert.deepEqual((await read(1)).body, { rev: 0, data: null });
});

test('combined slot quota counts UTF-8 bytes and replaced saves release space', async t => {
  const { api } = await fixture(t);
  const { cookie } = await api('register', 'POST', farmer);
  const put = (slot, rev, data) => api('saves/' + slot, 'PUT', { rev, data }, cookie);
  const big = { field: '田'.repeat(2 * 1024 * 1024) };
  const pair = await Promise.all([put(1, 0, big), put(3, 0, big)]);
  assert.deepEqual(pair.map(p => p.status).sort(), [200, 413]);
  assert.equal(pair.find(p => p.status === 413).body.error, 'quota_exceeded');
  const won = pair[0].status === 200 ? 1 : 3;
  assert.equal((await put(won, 1, { field: '' })).status, 200);
  assert.equal((await put(4 - won, 0, big)).status, 200);
});

test('oversized payloads and rapid authentication requests are rejected', async t => {
  const { api } = await fixture(t);
  const large = await api('login', 'POST', { username: 'x'.repeat(5000) });
  assert.equal(large.status, 413);
  assert.equal(large.body.error, 'too_large');
  for (let i = 0; i < 29; i++) {
    assert.equal((await api('login', 'POST', {})).status, 400);
  }
  assert.equal((await api('login', 'POST', {})).status, 429);
});

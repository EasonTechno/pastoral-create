// Standalone single-process server. Only the game UI is publicly reachable.
import { createServer } from 'node:http';
import { createHash, randomBytes, scrypt, timingSafeEqual } from 'node:crypto';
import { mkdir, open, readFile, realpath, rename, stat, unlink } from 'node:fs/promises';
import { dirname, extname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';

const ENTRY = fileURLToPath(import.meta.url);
const ROOT = dirname(dirname(ENTRY));
const QUOTA = 10 * 1024 * 1024;
const SESSION_SECONDS = 7 * 86400;
const ASSETS = new Set(['index.html', 'style.css', 'sw.js', 'manifest.webmanifest', 'icon.svg', 'icon-180.png', 'icon-192.png', 'icon-512.png', 'version.json']);
const MIME = {
  '.html': 'text/html', '.css': 'text/css', '.js': 'text/javascript', '.json': 'application/json',
  '.webmanifest': 'application/manifest+json', '.svg': 'image/svg+xml', '.txt': 'text/plain',
  '.png': 'image/png', '.webp': 'image/webp',
};
const derive = promisify(scrypt);
const digest = text => createHash('sha256').update(text).digest('hex');
const random = size => randomBytes(size).toString('hex');
const fail = (status, error, extra) => Object.assign(new Error(error), { status, result: { error, ...extra } });

function json(res, status, value) {
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(JSON.stringify(value));
}

async function assets(req, res, path) {
  if (req.method !== 'GET' && req.method !== 'HEAD') throw fail(405, 'method_not_allowed');
  const name = path === '/' ? 'index.html' : path.slice(1);
  if (!ASSETS.has(name) && !/^(src|vendor)\/([\w-]+\/)*[\w-][\w.-]*\.(js|css|svg|png|webp|txt)$/.test(name)) {
    throw fail(404, 'not_found');
  }
  const file = join(ROOT, name);
  // Reject symlinks even when their visible names match the public allowlist.
  if (await realpath(file) !== file) throw fail(404, 'not_found');
  const data = await readFile(file);
  const type = MIME[extname(file)];
  res.writeHead(200, {
    'Content-Type': type + (/^image\//.test(type) ? '' : '; charset=utf-8'),
    'Content-Length': data.byteLength, 'Cache-Control': 'no-cache',
  });
  res.end(req.method === 'HEAD' ? undefined : data);
}

async function body(req, max) {
  if (req.headers['content-type']?.split(';')[0].trim().toLowerCase() !== 'application/json') {
    throw fail(415, 'json_required');
  }
  if (Number(req.headers['content-length']) > max) throw fail(413, 'too_large');
  const chunks = [];
  let size = 0;
  for await (const chunk of req.iterator({ destroyOnReturn: false })) {
    size += chunk.byteLength;
    if (size > max) throw fail(413, 'too_large');
    chunks.push(chunk);
  }
  try {
    const value = JSON.parse(Buffer.concat(chunks).toString('utf8'));
    if (value && typeof value === 'object' && !Array.isArray(value)) return value;
  } catch { /* Invalid input */ }
  throw fail(400, 'invalid_json');
}

async function readRecord(file) {
  try { return JSON.parse(await readFile(file, 'utf8')); }
  catch (err) { if (err.code === 'ENOENT') return null; throw err; }
}

async function replaceRecord(file, text) {
  const temp = file + '.' + random(12) + '.tmp';
  const handle = await open(temp, 'wx', 0o600);
  try {
    try {
      await handle.writeFile(text);
      await handle.sync();
    } finally { await handle.close(); }
    await rename(temp, file);
  } catch (error) {
    await unlink(temp).catch(() => {});
    throw error;
  }
}

export async function createGameServer({
  dataDir = process.env.DATA_DIR || join(dirname(ENTRY), 'data'),
  publicOrigin = process.env.PUBLIC_ORIGIN || '',
} = {}) {
  await mkdir(dataDir, { recursive: true, mode: 0o700 });
  const storage = await realpath(dataDir);
  const origin = publicOrigin && new URL(publicOrigin).origin;
  const secure = origin.startsWith('https://');
  const sessions = new Map(), limits = new Map(), locks = new Map();
  const dummySalt = random(16);
  let authenticating = 0, transferring = 0, nextSweep = 0;

  // One queue per account keeps both the revision check and the total quota
  // check in the same transaction, including writes to different slots.
  async function serial(id, work) {
    const previous = locks.get(id) || Promise.resolve();
    const task = previous.catch(() => {}).then(work);
    locks.set(id, task);
    try { return await task; }
    finally { if (locks.get(id) === task) locks.delete(id); }
  }

  function limit(key, max) {
    const now = Date.now();
    if (now >= nextSweep) {
      for (const map of [sessions, limits]) {
        for (const [key, row] of map) if (row.until <= now) map.delete(key);
      }
      nextSweep = now + 60000;
    }
    let row = limits.get(key);
    if (!row || row.until <= now) {
      if (limits.size >= 8192) throw fail(429, 'rate_limited');
      row = { count: 0, until: now + 60000 };
      limits.set(key, row);
    }
    if (++row.count > max) throw fail(429, 'rate_limited');
  }

  function cookie(res, token) {
    res.setHeader('Set-Cookie', 'farm_sid=' + token + '; Path=/api; HttpOnly; SameSite=Strict; Max-Age=' +
      (token ? SESSION_SECONDS : 0) + (secure ? '; Secure' : ''));
  }

  async function authenticate(req, register) {
    const input = await body(req, 4096);
    const username = typeof input.username === 'string' ? input.username.normalize('NFKC').trim() : '';
    const password = input.password;
    if (!/^[\p{L}\p{N}_-]{2,24}$/u.test(username)) throw fail(400, 'invalid_username');
    if (typeof password !== 'string' || [...password].length < 8 || [...password].length > 128) {
      throw fail(400, 'invalid_password');
    }
    const id = digest(username.toLowerCase());
    const file = join(storage, id + '.account');
    limit('name:' + id, 12);
    if (authenticating >= 2) throw fail(429, 'rate_limited');
    authenticating++;
    try {
      return await serial(id, async () => {
        const existing = await readRecord(file);
        if (register && existing) throw fail(409, 'username_taken');
        const salt = register ? random(16) : existing?.salt || dummySalt;
        const hash = await derive(password, Buffer.from(salt, 'hex'), 32, {
          N: 32768, r: 8, p: 3, maxmem: 48 * 1024 * 1024,
        });
        if (register) {
          await replaceRecord(file, JSON.stringify({ username, salt, hash: hash.toString('hex') }));
        } else if (!existing || !timingSafeEqual(hash, Buffer.from(existing.hash, 'hex'))) {
          throw fail(401, 'invalid_credentials');
        }
        return { id, user: { username: existing?.username || username } };
      });
    } finally { authenticating--; }
  }

  async function save(req, id, slot) {
    const { rev, data } = await body(req, QUOTA + 256);
    if (!Number.isSafeInteger(rev) || rev < 0 || data === undefined) throw fail(400, 'invalid_save');
    const file = n => join(storage, id + '.' + n + '.save');
    return serial(id, async () => {
      const current = await readRecord(file(slot));
      const actual = current?.rev ?? 0;
      if (rev !== actual) throw fail(409, 'conflict', { rev: actual });
      // A cleared slot retains its revision so an old tab cannot restore it.
      const next = { rev: rev + 1, data };
      let text;
      try { text = JSON.stringify(next); }
      catch { throw fail(400, 'invalid_save'); }
      let total = Buffer.byteLength(text);
      for (const other of ['1', '2', '3']) {
        if (other === slot) continue;
        try { total += (await stat(file(other))).size; }
        catch (err) { if (err.code !== 'ENOENT') throw err; }
      }
      if (total > QUOTA) throw fail(413, 'quota_exceeded');
      await replaceRecord(file(slot), text);
      return next;
    });
  }

  async function api(req, res, path) {
    const ip = req.socket.remoteAddress;
    limit('api:' + ip, 240);
    const site = req.headers['sec-fetch-site'];
    const expected = origin || 'http://' + req.headers.host;
    if ((req.headers.origin && req.headers.origin !== expected) ||
        (site && site !== 'same-origin' && site !== 'none')) throw fail(403, 'invalid_origin');

    const raw = /(?:^|;\s*)farm_sid=([a-f0-9]{64})(?:;|$)/.exec(req.headers.cookie || '');
    const key = raw && digest(raw[1]);
    let session = sessions.get(key);
    if (session && session.until <= Date.now()) {
      sessions.delete(key);
      session = null;
    }
    if (path === '/api/me') {
      if (req.method !== 'GET') throw fail(405, 'method_not_allowed');
      return { user: session?.user || null };
    }
    if (path === '/api/logout') {
      if (req.method !== 'POST') throw fail(405, 'method_not_allowed');
      sessions.delete(key);
      cookie(res, '');
      return { user: null };
    }
    if (path === '/api/register' || path === '/api/login') {
      if (req.method !== 'POST') throw fail(405, 'method_not_allowed');
      limit('auth:' + ip, 30);
      const account = await authenticate(req, path === '/api/register');
      sessions.delete(key);
      if (sessions.size >= 4096) sessions.delete(sessions.keys().next().value);
      const token = random(32);
      sessions.set(digest(token), { ...account, until: Date.now() + SESSION_SECONDS * 1000 });
      cookie(res, token);
      return { user: account.user };
    }
    const slot = /^\/api\/saves\/([123])$/.exec(path)?.[1];
    if (!slot) throw fail(404, 'not_found');
    if (!session) throw fail(401, 'unauthorized');
    if (req.method !== 'GET' && req.method !== 'PUT') throw fail(405, 'method_not_allowed');
    if (transferring >= 8) throw fail(429, 'rate_limited');
    transferring++;
    try {
      if (req.method === 'GET') {
        return (await readRecord(join(storage, session.id + '.' + slot + '.save'))) ?? { rev: 0, data: null };
      }
      limit('write:' + session.id, 90);
      return await save(req, session.id, slot);
    } finally { transferring--; }
  }

  return createServer({ headersTimeout: 10000, requestTimeout: 30000 }, async (req, res) => {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('Referrer-Policy', 'same-origin');
    res.setHeader('Content-Security-Policy', "default-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; worker-src 'self' blob:; object-src 'none'; frame-ancestors 'none'; base-uri 'none'");
    try {
      const path = req.url.split('?')[0];
      if (path.startsWith('/api/')) json(res, 200, await api(req, res, path));
      else await assets(req, res, path);
    } catch (error) {
      if (res.destroyed) return;
      if (error.status) json(res, error.status, error.result);
      else if (error.code === 'ENOENT' || error.code === 'ENOTDIR') json(res, 404, { error: 'not_found' });
      else {
        console.error('Request failed', error.code || error.name);
        json(res, 500, { error: 'server_error' });
      }
    } finally {
      if (!req.readableEnded) req.resume();
    }
  });
}

if (process.argv[1] && resolve(process.argv[1]) === ENTRY) {
  const server = await createGameServer();
  const host = process.env.HOST || '127.0.0.1';
  server.listen(Number(process.env.PORT || 17890), host, () => {
    console.log('发条农庄 http://' + host + ':' + server.address().port);
  });
}

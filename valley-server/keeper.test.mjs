// Integration with a real Godot 4.4.1 project or a packaged Linux game.
// VALLEY_GAME=/path/to/game node --test keeper.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { mkdtempSync, readFileSync, rmSync, mkdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { gunzipSync } from 'node:zlib';
import { setTimeout as pause } from 'node:timers/promises';
import { spawn } from 'node:child_process';
import WebSocket from './vendor/ws/wrapper.mjs';
import { start } from './server.mjs';

const game = process.env.VALLEY_GAME;
const project = process.env.VALLEY_PROJECT;
const unpack = (p) => JSON.parse(gunzipSync(Buffer.from(p.blob, 'base64')));
const act = (op, args = []) => ({ t: 'action', command: { op, args } });

async function fixture(t) {
  const dataDir = mkdtempSync(join(tmpdir(), 'keeper-'));
  const clients = new Set();
  const serve = () => start({ game, project, dataDir, maxWorlds: 2, port: 0 });
  let service = await serve();
  t.after(async () => {
    for (const ws of clients) ws.terminate();
    await service.close();
    rmSync(dataDir, { force: true, recursive: true });
  });
  async function connect() {
    const ws = new WebSocket(service.url);
    clients.add(ws);
    const queue = [];
    ws.on('message', (raw) => queue.push(JSON.parse(raw)));
    await once(ws, 'open');
    async function wait(type, match = () => true) {
      const deadline = Date.now() + 10000;
      while (Date.now() < deadline) {
        const i = queue.findIndex((p) => p.t === type && match(p));
        if (i >= 0) return queue.splice(i, 1)[0];
        await pause(15);
      }
      assert.fail('waiting for ' + type + ' · ' + JSON.stringify(queue.map((p) => p.message || p.t)));
    }
    const send = (packet) => ws.send(JSON.stringify(packet));
    return {
      ws, send, wait,
      ask(packet, type, match) {
        send(packet);
        return wait(type, match);
      },
    };
  }
  async function player(username, register = true) {
    const client = await connect();
    client.welcome = await client.ask({ t: 'auth', v: 1, username, password: 'local-test-123', register }, 'welcome');
    assert.equal(client.welcome.keeper, true);
    return client;
  }
  return {
    connect, player, dataDir, url: service.url,
    async restart() {
      await service.close();
      service = await serve();
    },
  };
}

test('6.0 · authoritative worlds, permissions, concurrent farming, resume, empty farms, backup and restart',
  { skip: !game, timeout: 100000 }, async (t) => {
    const f = await fixture(t);
    const owner = await f.player('河畔农人');
    const guest = await f.player('访客甲');
    const second = await f.player('访客乙');
    const pack = { id: 'river', name: '河谷', script: 'on run\n  coins 5\nend', buttons: { run: '开门' }, crops: { wheat: { price: 99 } } };
    const settle = { t: 'settle', title: '河岸小庄', mods: [pack] };
    await owner.ask({ ...settle, mods: [{ ...pack, unsupported: true }] }, 'error');
    const room = await owner.ask({ ...settle, owner: '访客乙', blob: 'ignore' }, 'room');
    assert.equal(room.persistent, true);
    assert.equal(room.host, false);
    assert.equal(room.hostName, '河畔农人');
    assert.deepEqual(unpack(room).mods, [pack]);
    const code = room.code, visit = { t: 'join', code };
    const file = join(f.dataDir, 'worlds', code + '.json');
    const disk = () => JSON.parse(readFileSync(file, 'utf8'));
    assert.equal(disk().owner, '河畔农人');
    assert(!readFileSync(file, 'utf8').includes(room.ticket));
    assert.equal(unpack(disk()).farm_name, '河岸小庄');
    const again = await f.player('河畔农人', false);
    assert.equal(again.welcome.world.code, code);
    await again.ask(settle, 'error');
    await again.ask(visit, 'error');
    await owner.ask({ t: 'state', blob: room.blob }, 'error');
    await owner.ask({ t: 'save', slot: 1, rev: 0, blob: room.blob, summary: 'owner' }, 'error');
    const a = await guest.ask(visit, 'room');
    const b = await second.ask(visit, 'room');
    assert.equal(Object.keys(b.peers).length, 3);
    assert.equal(a.world.blocked, undefined);
    await guest.ask({ t: 'rights', access: 'closed' }, 'error');
    await guest.ask({ t: 'kick', who: room.hostName }, 'error');
    await guest.ask({ ...act('sleep'), who: room.hostName }, 'error');
    await guest.ask(act('program', ['toggle', 'river', 'run', 0]), 'error');
    await owner.ask({ t: 'rights', access: 'view' }, 'rights');
    await second.wait('rights', (p) => p.world.access === 'view');
    assert.match((await second.ask(act('field', [-3, 0, -3, 0, '收获', 'hoe', 'wheat', 0]), 'error')).message, /参观/);
    await owner.ask({ t: 'rights', access: 'edit' }, 'rights');
    await owner.ask({ t: 'leave' }, 'left');
    await guest.wait('peers', (p) => !(room.hostName in p.peers));

    // Same bed and signature, concurrent attempts, exactly one harvest.
    const harvest = act('place', [-3, 0, 'seed', 'wheat', 0, 'pwheat30']);
    guest.send(harvest);
    second.send(harvest);
    const replies = await Promise.all([guest.wait('state', (p) => p.replies['访客甲']),
      second.wait('state', (p) => p.replies['访客乙'])]);
    assert.equal(unpack(replies[0]).stats.harvest, 1);
    assert.equal(unpack(replies[1]).stats.harvest, 1);
    assert.equal(unpack(disk()).stats.harvest, 1);
    const plant = act('field', [-3, 0, -3, 0, '播种', 'seed', 'carrot', 0]);
    const planted = await second.ask(plant, 'state', (p) => p.replies['访客乙'] && unpack(p).stats.plant === 1);
    assert.equal(unpack(planted).plots['-3,0'].id, 'carrot');
    const water = act('seasons', ['water', 'carrot', '0/-3,0', 0, 0, 1]);
    await second.ask(water, 'state', (p) => unpack(p).seasons?.rev === 1);
    const works = act('works', ['play', '', 0, 0, 0, 0, 0, 0]);
    await guest.ask(works, 'state', (p) => unpack(p).works?.rev === 1);
    guest.ws.terminate();
    await second.ask({ t: 'leave' }, 'left');
    await pause(1150);
    const back = await f.connect();
    const resume = { t: 'resume', v: 1, ticket: a.ticket };
    assert.equal((await back.ask(resume, 'welcome')).username, '访客甲');
    const returned = await back.wait('room');
    assert.notEqual(returned.ticket, a.ticket);
    assert(unpack(returned).plots['-3,0'].growth > unpack(planted).plots['-3,0'].growth);
    await (await f.connect()).ask(resume, 'error');

    await owner.ask(visit, 'room');
    await owner.ask({ t: 'kick', who: '访客甲' }, 'rights', (p) => p.world.blocked.includes('访客甲'));
    await back.wait('left');
    await back.ask(visit, 'error');
    await owner.ask({ t: 'rights', access: 'closed' }, 'rights', (p) => p.world.access === 'closed');
    await second.ask(visit, 'error');
    const ran = await owner.ask(act('program', ['run', 'river', 'run', 0]), 'state', (p) => unpack(p).program?.rev === 1);
    assert.equal(unpack(ran).money, unpack(room).money + 5);
    const advanced = await owner.ask(act('sleep'), 'state', (p) => unpack(p).day === 2);
    assert.equal(unpack(advanced).day, 2);
    await f.restart();
    const farmer = await f.player('河畔农人', false);
    assert.equal(farmer.welcome.world.code, code);
    assert.equal(farmer.welcome.world.access, 'closed');
    assert.deepEqual(farmer.welcome.world.blocked, ['访客甲']);
    const visitor = await f.player('访客甲', false);
    await visitor.ask(visit, 'error');
    await visitor.ask({ t: 'backup', code, slot: 2, rev: 0 }, 'error');
    const backup = { t: 'backup', code, slot: 2, rev: 0 };
    await farmer.ask(backup, 'saved');
    await farmer.ask(backup, 'error');
    const saved = unpack(await farmer.ask({ t: 'load', slot: 2 }, 'loaded'));
    assert.equal(saved.plots['-3,0'].id, 'carrot');
    assert.equal(saved.day, 2);
    assert(saved.hour > unpack(advanced).hour);
    assert.equal(saved.reply, undefined);
    assert.deepEqual(saved.mods, [pack]);
    assert.equal(saved.program.by.river.runs, 1);
    assert.equal(saved.works.rev, 1);
    await farmer.ask(visit, 'room');
    await farmer.ask({ t: 'rights', access: 'edit' }, 'rights');
    await farmer.ask({ t: 'rights', allow: '访客甲' }, 'rights', (p) => !p.world.blocked.length);
    await visitor.ask(visit, 'room');
    await visitor.ask(act('neighbors', ['talk', 'he', '', 0, 2]), 'state', (p) => unpack(p).neighbors?.rev === 1);
    await visitor.ask(act('field', [-6, 0, -4, 0, '收获', 'hoe', 'wheat', 0]), 'state',
      (p) => unpack(p).stats.harvest >= 4);
    await visitor.ask(act('chronicle', ['fund', 0, 0, 2]), 'state', (p) => unpack(p).chronicle?.lens === 0);
    for (const day of [3, 4, 5]) await farmer.ask(act('sleep'), 'state', (p) => unpack(p).day === day);
    await visitor.ask(act('cosmos', ['found', 0, 0, 0]), 'state', (p) => unpack(p).cosmos?.rev === 1);
    await visitor.ask({ t: 'leave' }, 'left');
    const other = await visitor.ask({ t: 'settle', title: '向阳谷' }, 'room');
    assert.notEqual(other.code, code);
    assert.equal(unpack(other).stats.harvest, undefined);
    assert.equal(unpack(other).day, 1);
    assert.deepEqual(unpack(other).mods, []);
    await (await f.player('第三庄园')).ask(settle, 'error');
  });

test('6.0 · Godot lobby, replica sessions, local isolation and automatic reconnect',
  { skip: !game || !project, timeout: 60000 }, async (t) => {
    const f = await fixture(t);
    const home = join(f.dataDir, 'client');
    mkdirSync(home, { mode: 0o700 });
    const child = spawn(resolve(game), [
      '--headless', '--path', resolve(project), '--max-fps', '30',
      '--script', 'res://tests/keeper_client.gd', '--', f.url, home,
    ], {
      timeout: 45000,
      env: { ...process.env, HOME: home, APPDATA: home, XDG_CONFIG_HOME: home, XDG_DATA_HOME: home,
        XDG_CACHE_HOME: home, GODOT_SILENCE_ROOT_WARNING: '1' },
    });
    let output = '', errors = '';
    child.stdout.on('data', (s) => { output += s; });
    child.stderr.on('data', (s) => { errors += s; });
    const [status] = await once(child, 'close');
    assert.equal(errors, '', output);
    assert.equal(status, 0, output);
    assert.match(output, /PASS keeper/);
  });

test('6.0 · guest opens the atlas, repairs a beacon and restores six new ledgers from cloud',
  { skip: !game, timeout: 90000 }, async (t) => {
    const engine = await fixture(t);
    const host = await engine.player('谷仓主人');
    const guest = await engine.player('桃林访客');
    const {code} = await host.ask({t: 'settle', title: '蓝晶村', mods: []}, 'room');
    await guest.ask({t: 'join', code}, 'room');
    const send = async (op, args, match) => unpack(await guest.ask(act(op, args), 'state', p => match(unpack(p))));
    const harvest = await send('field', [-6,0,-3,0,'收获','hoe','wheat',0], s => s.stats.harvest >= 3);
    const bank = harvest.bank.wheat;
    assert.ok(bank.length >= 2);
    const stamp = bank.flat().reduce((n,a) => (n * 31 + a + 1) % 1000000, bank.length);
    for (const day of [2,3,4,5]) {
      await host.ask(act('sleep'), 'state', p => unpack(p).day === day);
    }
    await send('garden', ['register','wheat',0,0,1,0,stamp,0], s => s.garden?.rev === 1);
    await send('social', ['read',0,1,0,5], s => s.social?.rev === 1);
    await send('fauna', ['adopt',0,0,0,0,5], s => s.fauna?.rev === 1);
    await send('decor', ['put',1120,1,0,0,0,0,5], s => s.decor?.rev === 1);
    await send('galley', ['supply',0,1,0,5], s => s.galley?.rev === 1);
    await send('galley', ['cook',0,1,1,5], s => s.galley?.rev === 2);
    const paid = await send('routes', ['light',1,0,0,5], s => s.routes?.rev === 1);
    assert.equal(paid.stats.beacon, 1);
    await guest.ask({t: "leave"}, "left");
    await host.ask({t: "leave"}, "left");
    await host.ask({t: 'backup',code,slot: 1,rev: 0}, 'saved');
    const restored = unpack(await host.ask({t: 'load',slot: 1}, 'loaded'));
    for (const key of ['garden','social','fauna','decor','galley','routes']) {
      assert.deepEqual(restored[key], paid[key],key);
    }
    assert.equal(restored.galley.shelf[0][1],1);
    assert.equal(restored.routes.lights[1],1);
  });

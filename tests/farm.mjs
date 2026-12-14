import {test} from 'node:test'
import assert from 'node:assert/strict'
import {Farm, newGame, validate, goals, crops, cost, orders, crafts, geneName, cross,
  stage, weather, daylight, hot} from '../src/farm.js'
import {elev, terrain, feature, solid} from '../src/world.js'
import {createMachine, feed} from '../src/industry.js'

const restore = s => validate(JSON.parse(JSON.stringify(s)))
const newFarm = () => new Farm(newGame())

test('all nine goals are reachable with starter crops, even at minimum yield', () => {
  const f = newFarm(), s = f.s
  assert.equal(f.claim(), false)
  assert.equal(f.travel(1), false)
  for (const p of Object.values(s.plots)) p.genes = [0, 0, 0]
  const claim = () => {
    const n = s.quest, before = s.money
    assert.equal(f.claim(), true, goals[n][0])
    assert.equal(s.quest, n + 1)
    assert.ok(s.money >= before + goals[n][4])
    assert.deepEqual(restore(s), s)
  }
  const row = [-6, -5, -4, -3, -2]
  for (const x of row) assert.equal(f.act(x, -1, 'hand'), true)
  claim()
  for (const x of row) assert.equal(f.act(x, -1, 'hoe'), true)
  claim()
  for (const x of row.slice(0, 4)) assert.equal(f.act(x, -1, 'can'), true)
  claim()
  assert.equal(f.trade('wheat', 8, false), true)
  claim()
  for (const [x, z] of [[-7, -1], [-6, 7], [5, 6], [-10, 0], [-5, 7]]) {
    assert.equal(f.act(x, z, 'pick'), true)
  }
  claim()
  assert.ok(f.breed('wheat', 0, 1))
  claim()
  for (let x = -4; x <= -2; x++) assert.equal(f.act(x, 6, 'belt'), true)
  claim()
  for (const k of Object.keys(s.plots)) f.harvest(k)
  assert.equal(f.order(0), true)
  assert.equal(f.order(0), false)
  assert.equal(f.order(2), true)
  claim()
  f.sleep()
  for (const k of Object.keys(s.plots)) f.harvest(k)
  for (const id in crops) assert.equal(f.trade(id, s.inv[id], false), true)
  for (let i = 0; i < 3; i++) assert.equal(f.research(), true)
  assert.equal(f.research(), false)
  for (const [id, qty] of Object.entries(crafts.rocket[0])) assert.equal(f.trade(id, qty, true), true)
  assert.equal(f.craft('rocket'), true)
  assert.equal(f.travel(1), true)
  claim()
  assert.equal(s.quest, goals.length)
  assert.equal(f.claim(), false)
  assert.ok(s.money >= 0 && s.level > 1)
})

test('buying, selling, exchanging and crafting only charge successful actions', () => {
  const f = newFarm(), s = f.s, before = restore(s)
  for (const id of ['unknown', 'seed_unknown', 'hoe', 'rocket', 'assembler']) {
    assert.equal(f.trade(id, 1, true), false)
  }
  for (const qty of [0, -2, 1.25, Infinity, 5000]) assert.equal(f.trade('wood', qty, true), false)
  assert.equal(f.trade('seed_wheat', 1, false), false)
  assert.equal(f.trade('wood', 1000, false), false)
  assert.equal(f.craft('chip'), false)
  assert.equal(f.craft('bad'), false)
  assert.equal(f.order(0), false)
  assert.deepEqual(s, before)
  assert.equal(f.trade('wood', 1, true), true)
  assert.equal(f.trade('wood', 1, false), true)
  assert.equal(s.money, before.money - cost(s, 'wood', true) + cost(s, 'wood'))
  assert.equal(s.inv.wood, before.inv.wood)
  assert.equal(f.craft('iron'), true)
  assert.equal(s.inv.ore, before.inv.ore - 2)
  assert.equal(s.inv.coal, before.inv.coal - 1)
  assert.equal(s.inv.iron, 1)
  const o = orders(s)[2], money = s.money
  assert.equal(f.order(2), true)
  assert.equal(s.money, money + o.reward)
  assert.equal(s.inv[o.id], before.inv[o.id] - o.n)
  assert.equal(orders(s)[2].done, true)
  assert.equal(hot(s, 'potato'), true)
  f.sleep()
  assert.equal(hot(s, 'potato'), false)
  assert.equal(orders(s)[2].done, false)
})

test('genetic crosses use two parents, consume preferred seeds first and inherit traits', () => {
  const f = newFarm(), s = f.s
  s.plots['-6,0'].genes = [0, 2, 0]
  s.plots['-5,0'].genes = [2, 0, 2]
  assert.deepEqual(f.harvest('-6,0'), {wheat: 2})
  assert.deepEqual(f.harvest('-5,0'), {wheat: 3})
  assert.equal(f.harvest('-5,0'), null)
  const money = s.money
  assert.equal(f.breed('wheat', 0, 0), false)
  assert.equal(f.breed('wheat', 0, 9), false)
  assert.equal(f.breed('bad', 0, 1), false)
  const g = f.breed('wheat', 0, 1)
  assert.deepEqual(g, [1, 1, 1])
  assert.equal(geneName(g), 'Aa Bb Cc')
  assert.deepEqual(cross([2, 0, 2], [2, 0, 2]), [2, 0, 2])
  assert.equal(s.money, money - 12)
  assert.equal(s.strains.wheat.length, 3)
  const normal = s.inv.seed_wheat
  f.act(-6, 0, 'hoe')
  assert.equal(s.inv.seed_wheat, normal)
  assert.equal(s.strains.wheat.length, 2)
  assert.deepEqual(s.plots['-6,0'].genes, g)
  assert.equal(f.water('-6,0'), true)
  assert.equal(f.water('-6,0'), false)
  f.tick(10)
  assert.equal(stage(s.plots['-6,0']), 1)
  assert.equal(f.harvest('-6,0'), null)
  f.tick(16)
  assert.deepEqual(f.harvest('-6,0', true), {wheat: 3})
  assert.deepEqual(s.plots['-6,0'].genes, g)
  assert.equal(s.plots['-6,0'].growth, 0)
  assert.equal(s.inv.wheat, 5)
  for (const k in s.plots) f.harvest(k)
  assert.equal(s.bank.wheat.length, 8)
  restore(s)
})

test('natural midnight rotates orders once, predawn sleep keeps them and rain wets fields', () => {
  const f = newFarm(), s = f.s
  s.hour = 23.999
  s.orders[0] = true
  f.tick(.2)
  assert.equal(s.day, 2)
  assert.ok(s.hour >= 0 && s.hour < .01)
  assert.equal(daylight(s), 0)
  assert.deepEqual(s.orders, {})
  assert.equal(weather(s), 'cloud')
  s.orders[1] = true
  f.sleep()
  assert.equal(s.day, 2)
  assert.equal(s.hour, 6)
  assert.equal(s.orders[1], true)
  f.sleep()
  assert.equal(s.day, 3)
  assert.equal(s.hour, 6)
  assert.equal(weather(s), 'rain')
  assert.equal(s.plots['2,3'].growth, 1)
  assert.equal(s.machines['1,-6'].progress, 0)
  f.tick(.2)
  assert.equal(s.plots['2,3'].wet, 80)
  assert.equal(s.stats.water, undefined)
})

test('fixed simulation steps produce the same factory output across frame rates and saves', () => {
  const a = newFarm(), b = new Farm(restore(a.s))
  a.tick(60)
  for (let i = 0; i < 30 * 60; i++) b.tick(1 / 60)
  const resumed = new Farm(restore(b.s))
  resumed.tick(30)
  assert.deepEqual(a.s, resumed.s)
  assert.deepEqual(a.s.machines['5,-6'].output, {iron: 6})
})

test('mining, fuel and equipment recovery preserve local deposits and all unspent stock', () => {
  const f = newFarm(), s = f.s
  assert.equal(feature(s, 5, 6), 'copper')
  assert.equal(f.act(5, 6, 'pick'), true)
  assert.equal(s.edits['5,6'].deposit, 'copper')
  assert.equal(f.trade('miner', 1, true), true)
  assert.equal(f.trade('boiler', 1, true), true)
  assert.equal(f.act(5, 6, 'miner'), true)
  assert.equal(f.act(4, 6, 'boiler'), true)
  assert.deepEqual(f.act(5, 6, 'hand'), {menu: 'machine', k: '5,6'})
  const boiler = s.machines['4,6']
  const coal = s.inv.coal, copper = s.inv.copper
  f.tick(9)
  assert.equal(s.machines['5,6'].progress, 0)
  assert.equal(feed(boiler, s.inv, 'coal', 3), 3)
  f.tick(8)
  assert.deepEqual(s.machines['5,6'].output, {copper: 1})
  assert.equal(boiler.input.coal, 2)
  assert.ok(boiler.fuel > 0)
  assert.deepEqual(restore(s), s)
  f.act(4, 6, 'hand', true)
  f.act(5, 6, 'pick')
  assert.equal(s.inv.miner, 1)
  assert.equal(s.inv.boiler, 1)
  assert.equal(s.inv.coal, coal - 1)
  assert.equal(s.inv.copper, copper + 1)
  assert.equal(s.edits['5,6'].deposit, 'copper')
})

test('equipment and terrain respect facilities, bridges, block layers and bedrock', () => {
  const f = newFarm(), s = f.s
  for (const [x, z, menu] of [[-7, -6, 'home'], [4, -12, 'craft'], [-1, -10, 'market'], [1, -3, 'help']]) {
    assert.deepEqual(f.act(x, z, 'hand'), {menu})
  }
  assert.equal(f.act(8, -4, 'pick'), false)
  assert.equal(f.act(0, 1, 'chest'), false)
  assert.equal(f.act(-2, 5, 'pick'), false)
  const start = elev(s, -4, 6)
  const grass = s.inv.grass, stone = s.inv.stone
  f.act(-4, 6, 'grass')
  f.act(-4, 6, 'stone')
  assert.equal(elev(s, -4, 6), start + 2)
  assert.equal(terrain(s, -4, 6), 'stone')
  assert.equal(f.act(-4, 6, 'hoe'), false)
  f.act(-4, 6, 'pick')
  assert.equal(terrain(s, -4, 6), 'grass')
  f.act(-4, 6, 'pick')
  assert.equal(s.inv.grass, grass)
  assert.equal(s.inv.stone, stone)
  assert.equal(elev(s, -4, 6), start)
  assert.equal(f.act(-4, 6, 'chest'), true)
  assert.equal(solid(s, -4, 6), true)
  f.act(-4, 6, 'pick')
  for (let h = start; h > -3; h--) assert.equal(f.act(-4, 6, 'pick'), true)
  assert.equal(f.act(-4, 6, 'pick'), false)
  assert.equal(elev(s, -4, 6), -3)
  restore(s)
})

test('planet travel preserves each landscape and only runs the current planet', () => {
  const f = newFarm(), s = f.s
  s.inv.rocket = 1
  assert.equal(f.travel(99), false)
  const starting = restore(s)
  assert.equal(f.travel(2), true)
  assert.deepEqual(s.machines, {})
  s.machines['0,0'] = createMachine('miner', 0, 0)
  s.machines['1,0'] = createMachine('solar', 1, 0)
  f.tick(8)
  assert.deepEqual(s.machines['0,0'].output, {crystal: 1})
  const resumed = new Farm(restore(s))
  resumed.travel(0)
  assert.deepEqual(resumed.s.machines, starting.machines)
  assert.deepEqual(resumed.s.plots, starting.plots)
  assert.equal(resumed.s.inv.rocket, 1)
  resumed.travel(2)
  assert.deepEqual(resumed.s.machines, s.machines)
  assert.equal(resumed.s.worlds[2], undefined)
  restore(resumed.s)
})

test('save imports reject malformed or unsafe display, economy, machine and world data', () => {
  const initial = newGame()
  const bad = [
    s => { s.v = 0 }, s => { s.settings.volume = '1' }, s => { s.settings.music = 'true' },
    s => { s.settings.quality = 'bad' }, s => { s.log = ['<text>'] }, s => { s.orders[3] = true },
    s => { s.hour = 24 }, s => { s.day = 0 }, s => { s.level = 0 }, s => { s.player.face = NaN },
    s => { s.money = -2 }, s => { s.tech = 4 }, s => { s.inv.wood = -1 }, s => { s.inv.bad = 1 },
    s => { s.stats.mine = '2' }, s => { s.strains.beet.push([0, 1, 3]) },
    s => { s.plots['2,2'].growth = 3 }, s => { s.plots['2,2'].wet = '0' },
    s => { s.machines['1,-7'].x = 2 }, s => { s.machines['1,-6'].output.ore = -1 },
    s => { delete s.machines['3,-6'].input }, s => { s.machines['3,-6'].recipe = 'unknown' },
    s => { s.machines['3,-6'].status = '<text>' }, s => { s.machines['1,-7'].net.supply = '10' },
    s => { s.props['0,4'] = 'unknown' }, s => { s.edits['1,2'] = {h: 1, type: 'unknown'} },
    s => { s.worlds[2] = {plots: {}, edits: {}, machines: {}, props: {}, money: 14} },
    s => { s.worlds[1] = {plots: {}, edits: {}, machines: {}, props: {bad: 'fence'}} }
  ]
  for (const change of bad) {
    const copy = structuredClone(initial)
    change(copy)
    assert.throws(() => validate(copy), undefined, change.toString())
  }
})

test('field machinery waters and reseeds without crediting manual watering or double-paying crops', () => {
  const f = newFarm(), s = f.s
  s.plots = {'1,0': {id: 'carrot', growth: 1, wet: 0, genes: [2, 2, 2]}}
  s.machines = {
    '0,0': createMachine('harvester', 0, 0),
    '0,1': createMachine('chest', 0, 1),
    '0,-1': createMachine('solar', 0, -1),
    '1,-1': createMachine('sprinkler', 1, -1)
  }
  const seeds = s.inv.seed_carrot
  f.tick(6)
  assert.equal(s.stats.harvest, 1)
  assert.equal(s.stats.water, undefined)
  assert.equal(s.inv.carrot, undefined)
  assert.equal(s.inv.seed_carrot, seeds)
  assert.deepEqual(s.machines['0,1'].output, {carrot: 3})
  assert.deepEqual(s.plots['1,0'].genes, [2, 2, 2])
  assert.ok(s.plots['1,0'].growth < 1 && s.plots['1,0'].wet > 0)
  restore(s)
})

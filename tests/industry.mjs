import {test} from 'node:test'
import assert from 'node:assert/strict'
import {machines, recipes, createMachine, tickIndustry, accepts, feed, take} from '../src/industry.js'
import {Farm, crops, newGame, validate} from '../src/farm.js'

const dt = .2
const world = (...group) => ({machines: Object.fromEntries(group.map(m => [m.x + ',' + m.z, m]))})
function run(state, seconds, sun = 1, api = {}) {
  for (let i = 0; i < Math.round(seconds / dt); i++) tickIndustry(state, dt, sun, api)
}
function near(actual, expected) {
  assert.ok(Math.abs(actual - expected) < 1e-7, actual + ' should be close to ' + expected)
}

test('all 21 machines can be saved and operated in isolation', () => {
  assert.equal(Object.keys(machines).length, 21)
  const valid = new Set(accepts(createMachine('chest', 0, 0)))
  for (const [id, def] of Object.entries(machines)) {
    for (const item of Object.keys(def.cost)) assert.ok(valid.has(item))
    const m = createMachine(id, 0, 0)
    run(world(m), 1, 0)
    assert.deepEqual(JSON.parse(JSON.stringify(m)), m)
    assert.ok(m.progress >= 0 && m.progress <= 1 && m.status.length > 0)
    for (const item of accepts(m)) assert.ok(valid.has(item))
  }
})

test('a starter line costs less than the starting purse and ships six ingots in a minute', () => {
  const line = ['solar', 'miner', 'belt', 'furnace', 'belt', 'chest']
  assert.ok(line.reduce((n, id) => n + machines[id].price, 0) < 360)
  const start = () => line.map((id, z) => createMachine(id, 1, z))
  const a = world(...start())
  const b = world(...start().reverse())
  run(a, 60)
  run(b, 17.4)
  const resumed = JSON.parse(JSON.stringify(b))
  run(resumed, 42.6)
  assert.deepEqual(a, resumed)
  assert.deepEqual(a.machines['1,5'].output, {iron: 6})
  assert.deepEqual(a.machines['1,3'].input, {ore: 1})
})

test('every recipe can be selected, supplied by hand and collected exactly once', () => {
  for (const [id, list] of Object.entries(recipes)) {
    for (const r of list) {
      const m = createMachine(id, 0, 0)
      m.recipe = r.out
      const inv = {...r.input}
      assert.deepEqual(accepts(m), Object.keys(r.input))
      for (const [item, qty] of Object.entries(r.input)) {
        assert.equal(feed(m, inv, item, 99), qty)
        assert.equal(inv[item], 0)
      }
      const s = world(m, createMachine('solar', -1, 0))
      run(s, r.time - dt)
      assert.deepEqual(m.output, {})
      assert.deepEqual(m.input, r.input)
      run(s, dt)
      assert.deepEqual(m.input, {})
      assert.deepEqual(m.output, {[r.out]: r.qty})
      assert.equal(take(m, inv), r.qty)
      assert.equal(take(m, inv), 0)
      assert.equal(inv[r.out], r.qty)
    }
  }
})

test('auto recipes rotate and a manual change cannot inherit progress or destroy ingredients', () => {
  const m = createMachine('assembler', 0, 0)
  const s = world(m, createMachine('solar', 0, -1))
  const inv = {wood: 2, iron: 3, wheat: 10, crystal: 20}
  assert.equal(feed(m, inv, 'iron', 3), 3)
  assert.equal(feed(m, inv, 'wood', 2), 2)
  assert.equal(feed(m, inv, 'wheat', 1.5), 1)
  assert.equal(feed(m, inv, 'crystal', 20), 16)
  assert.equal(feed(m, inv, 'crystal', -2), 0)
  run(s, 14)
  assert.deepEqual(m.output, {gear: 1, plank: 2, flour: 1})
  run(s, 6)
  m.recipe = 'plank'
  assert.equal(feed(m, inv, 'wheat'), 0)
  run(s, 1)
  near(m.progress, .25)
  assert.equal(take(m, inv), 4)
  assert.equal(take(m, inv, true), 19)
  assert.deepEqual(m.input, {})
  assert.equal(m.progress, 0)
  assert.equal(inv.crystal, 20)
  assert.equal(inv.iron, 2)
  assert.equal(inv.wood, 1)
})

test('diagonals do not conduct, cables join grids and shortages slow machines equally', () => {
  const solar = createMachine('solar', 0, 0)
  const a = createMachine('miner', 1, 1)
  const b = createMachine('miner', 2, 1)
  const s = world(solar, a, b)
  run(s, 4)
  assert.equal(a.progress, 0)
  assert.equal(solar.net.demand, 0)
  s.machines['0,1'] = createMachine('cable', 0, 1)
  run(s, 4, .3)
  near(a.progress, .25)
  near(b.progress, .25)
  assert.equal(solar.net.demand, 6)
  assert.equal(a.net.supply, 3)
  delete s.machines['0,1']
  run(s, 2)
  near(a.progress, .25)
  assert.equal(a.powered, false)
  assert.equal(a.net.supply, 0)
})

test('solar surplus charges batteries, then lamps drain storage before using fuel', () => {
  const lamp = createMachine('lamp', 1, 0)
  const battery = createMachine('battery', -1, 0)
  const boiler = createMachine('boiler', -2, 0)
  const s = world(createMachine('solar', 0, 0), lamp, battery, boiler)
  feed(boiler, {wood: 1}, 'wood')
  run(s, 10)
  near(battery.charge, 80)
  assert.equal(lamp.powered, false)
  run(s, 79, 0)
  near(battery.charge, 1)
  assert.equal(boiler.input.wood, 1)
  assert.equal(lamp.powered, true)
  run(s, 2, 0)
  near(battery.charge, 0)
  assert.deepEqual(boiler.input, {})
  near(boiler.fuel, machines.boiler.fuel.wood - 1)
  run(s, 109, 0)
  assert.equal(lamp.powered, false)
  run(s, 70)
  near(battery.charge, machines.battery.capacity)
})

test('a full chest backs up its line, and each item advances one tile at most', () => {
  const a = createMachine('fastBelt', 2, 0, 3)
  const b = createMachine('belt', 1, 0, 2)
  const chest = createMachine('chest', 1, -1)
  const s = world(a, b, chest)
  const inv = {berry: 200, bread: 1, gear: 1}
  assert.equal(feed(chest, inv, 'berry', 200), 120)
  assert.equal(feed(a, inv, 'bread'), 1)
  run(s, .4, 0)
  assert.deepEqual(a.output, {})
  assert.equal(b.output.bread, 1)
  assert.equal(b.progress, 0)
  feed(a, inv, 'gear')
  run(s, 3, 0)
  assert.equal(a.progress, 1)
  assert.equal(b.progress, 1)
  assert.equal(take(chest, inv), 120)
  run(s, dt, 0)
  assert.deepEqual(chest.output, {bread: 1})
  assert.deepEqual(b.output, {gear: 1})
  assert.equal(b.progress, 0)
  run(s, 1, 0)
  assert.equal(take(chest, inv), 2)
  assert.deepEqual(inv, {berry: 200, bread: 1, gear: 1})
})

test('merging two continuously loaded lines serves each inlet fairly', () => {
  const west = createMachine('fastBelt', -1, 0, 1)
  const north = createMachine('fastBelt', 0, -1, 0)
  const middle = createMachine('belt', 0, 0, 1)
  const box = createMachine('ironBox', 1, 0)
  const s = world(west, north, middle, box)
  const inv = {carrot: 100, pumpkin: 100}
  for (let i = 0; i < 210; i++) {
    feed(west, inv, 'carrot')
    feed(north, inv, 'pumpkin')
    run(s, dt)
  }
  assert.ok(box.output.carrot >= 20)
  assert.ok(Math.abs(box.output.carrot - box.output.pumpkin) <= 1)
  for (const m of [west, north, middle, box]) take(m, inv)
  assert.deepEqual(inv, {carrot: 100, pumpkin: 100})
})

test('a jammed mine stops consuming power and querying the deposit until unloaded', () => {
  const m = createMachine('deepMiner', 0, 0)
  const s = world(m, createMachine('solar', -1, 0))
  let calls = 0
  const api = {mined(x, z) { assert.deepEqual([x, z], [0, 0]); calls++; return 'copper' }}
  run(s, 150, 1, api)
  assert.equal(calls, 12)
  assert.equal(m.net.demand, 0)
  assert.equal(take(m, {}), 24)
  run(s, 5, 1, api)
  assert.deepEqual(m.output, {copper: 2})
})

test('sprinklers and harvesters cover a 5×5 square and leave distant crops untouched', () => {
  const water = new Set()
  const crops = new Map([['-2,-2', {beet: 2}], ['2,2', {wheat: 3}], ['3,2', {berry: 1}]])
  const api = {
    water(x, z) { water.add(x + ',' + z) },
    harvest(x, z) {
      const key = x + ',' + z
      const result = crops.get(key)
      crops.delete(key)
      return result || null
    }
  }
  const solar = createMachine('solar', 0, -1)
  const w = createMachine('sprinkler', 0, 0)
  run(world(w, solar), 6, 1, api)
  assert.equal(water.size, 24)
  assert.ok(water.has('-2,2') && water.has('2,-2') && !water.has('0,0'))
  const h = createMachine('harvester', 0, 0)
  const s = world(h, solar)
  run(s, 2, 1, api)
  assert.equal(crops.size, 2)
  run(s, 4, 1, api)
  assert.deepEqual(h.output, {beet: 2, wheat: 3})
  assert.equal(crops.size, 1)
  h.output = {potato: 23}
  crops.set('1,2', {beet: 3})
  crops.set('2,1', {beet: 3})
  run(s, 6, 1, api)
  assert.equal(crops.size, 2)
  assert.deepEqual(h.output, {potato: 23, beet: 3})
})

test('a saturated belt loop neither duplicates nor discards cargo when a gap opens', () => {
  const loop = [
    createMachine('belt', 0, 0, 1), createMachine('fastBelt', 1, 0, 0),
    createMachine('belt', 1, 1, 3), createMachine('fastBelt', 0, 1, 2)
  ]
  const s = world(...loop)
  const inv = {glass: 1, crystal: 1, plate: 1, ore: 1}
  const original = {...inv}
  Object.keys(inv).forEach((id, i) => feed(loop[i], inv, id))
  run(s, 10, 0)
  assert.ok(loop.every(m => m.progress === 1))
  assert.equal(take(loop[1], inv), 1)
  run(s, 45, 0)
  for (const m of loop) take(m, inv)
  assert.deepEqual(inv, original)
})

test('a recipe change releases waiting cargo and power loss never double-charges inputs', () => {
  const belt = createMachine('belt', 0, 0)
  const furnace = createMachine('furnace', 0, 1)
  const s = world(belt, furnace, createMachine('solar', 1, 0))
  furnace.recipe = 'glass'
  feed(belt, {ore: 1}, 'ore')
  run(s, 2)
  assert.equal(belt.output.ore, 1)
  assert.deepEqual(furnace.input, {})
  furnace.recipe = 'iron'
  run(s, 3.2)
  near(furnace.progress, .5)
  run(s, 10, 0)
  near(furnace.progress, .5)
  assert.deepEqual(furnace.input, {ore: 1})
  run(s, 3)
  assert.deepEqual(furnace.input, {})
  assert.deepEqual(furnace.output, {iron: 1})
})

test('a maximum .pcmod harvest survives pack removal, reload and a blocked outlet exactly once', () => {
  const s = newGame(), h = createMachine('harvester', 0, 0)
  s.machines = world(h, createMachine('solar', -1, 0)).machines
  s.plots = {
    '1,0': {id: 'wheat', growth: 1, genes: [2, 0, 0], wet: 0},
    '2,2': {id: 'beet', growth: 1, genes: [0, 0, 0], wet: 0}
  }
  h.output = {carrot: 23}
  const oldYield = crops.wheat[3]
  try {
    crops.wheat[3] = 100
    new Farm(s).tick(2)
  } finally {
    crops.wheat[3] = oldYield
  }
  assert.deepEqual(h.output, {carrot: 23, wheat: 101})
  const resumed = validate(JSON.parse(JSON.stringify(s)))
  const f = new Farm(resumed), loaded = resumed.machines['0,0']
  f.tick(6)
  assert.equal(resumed.stats.harvest, 1)
  assert.equal(resumed.plots['2,2'].growth, 1)
  const inv = {}
  assert.equal(take(loaded, inv), 124)
  assert.equal(take(loaded, inv), 0)
  assert.deepEqual(inv, {carrot: 23, wheat: 101})
  f.tick(2)
  assert.deepEqual(loaded.output, {beet: 2})
  assert.equal(resumed.stats.harvest, 2)
  h.output.wheat++
  assert.throws(() => validate(s))
})

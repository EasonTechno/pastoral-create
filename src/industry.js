// Power is measured in kW, stored energy in kJ and cycle times in seconds.
// Only the plain data returned by createMachine needs to be saved.
const machine = (name, price, cost, tech, desc, options) =>
  ({name, price, cost, tech, desc, power: 0, supply: 0, ...options})

export const machines = {
  miner: machine('采矿机', 65, {wood: 4, stone: 5}, 0,
    '采集露天矿石后，原地建机可继续开采。每 8 秒产 1 份，普通地面产铁矿石。', {power: 3, time: 8}),
  furnace: machine('熔炉', 70, {stone: 6, wood: 3}, 0,
    '用电冶炼铁矿，也能烧砖、制炭、熔玻璃和烤面包。', {power: 3}),
  belt: machine('传送带', 10, {wood: 1}, 0,
    '每秒沿箭头输送 1 件物品。可以转弯、合流和导电。', {belt: true, time: 1, capacity: 1}),
  chest: machine('木箱', 20, {wood: 4}, 0,
    '放在生产线末端，可收存共 120 件物品。', {store: true, capacity: 120}),
  solar: machine('太阳能板', 90, {wood: 4, stone: 6}, 0,
    '白天最多发电 10 千瓦。机器和电缆相邻即可通电。', {supply: 10}),
  cable: machine('电缆', 8, {stone: 1}, 0,
    '连接上下左右的机器与电源。可用来跨过空地。'),
  boiler: machine('蒸汽锅炉', 85, {stone: 8, wood: 3}, 0,
    '烧煤或木材供电，最多 6 千瓦。只在电量不足时消耗燃料。',
    {supply: 6, fuel: {coal: 270, wood: 108}}),
  lamp: machine('路灯', 35, {wood: 2, stone: 2}, 0,
    '黄昏自动点亮，天亮自动熄灭。', {power: 1}),
  assembler: machine('组装机', 165, {iron: 3, wood: 4}, 1,
    '加工齿轮、木板和面粉，也能组装芯片。', {power: 4}),
  smelter: machine('炼铁炉', 150, {iron: 2, brick: 4}, 1,
    '用煤炭批量炼铁，或将细沙和煤炭熔成玻璃。', {power: 4}),
  ironBox: machine('铁箱', 125, {iron: 3, wood: 2}, 1,
    '可收存共 500 件物品，适合大型生产线。', {store: true, capacity: 500}),
  generator: machine('发电机', 180, {iron: 3, copper: 2, gear: 1}, 1,
    '烧煤或木材补足电力，最多 15 千瓦，比锅炉节省燃料。',
    {supply: 15, fuel: {coal: 600, wood: 240}}),
  sprinkler: machine('洒水器', 140, {iron: 2, wood: 3}, 1,
    '每 6 秒浇灌周围 5 × 5 格内的农田。', {power: 2, time: 6}),
  deepMiner: machine('深层采矿机', 395, {iron: 6, gear: 3, copper: 2}, 2,
    '每 5 秒采出 2 份当地矿物，普通地面产铁矿石。', {power: 6, time: 5}),
  fastBelt: machine('高速传送带', 30, {iron: 1}, 2,
    '每 0.4 秒向前输送 1 件物品。可接普通传送带。', {belt: true, time: .4, capacity: 1}),
  compressor: machine('压缩机', 205, {iron: 4, gear: 2}, 2,
    '将铁锭压成钢板，岩石磨成细沙，或将煤炭压成星晶。', {power: 4}),
  refinery: machine('精炼机', 255, {glass: 3, gear: 2, iron: 2}, 2,
    '从铁矿石提取赤铜，或精制星晶和玻璃。', {power: 5}),
  foundry: machine('铸造厂', 320, {iron: 5, gear: 2, brick: 6}, 2,
    '用铁锭和煤炭批量铸造齿轮，也能从铁矿石直接铸造钢板。', {power: 6}),
  battery: machine('蓄电池', 210, {iron: 3, copper: 2, glass: 2}, 2,
    '储存多余太阳能，最多 480 千焦。每秒充放电上限 8 千焦。',
    {capacity: 480, rate: 8}),
  harvester: machine('收割机', 345, {iron: 4, gear: 3, plate: 2}, 2,
    '每 2 秒收割周围 5 × 5 格内的一块成熟作物，自动补种，向前输出。', {power: 4, time: 2}),
  reactor: machine('星晶反应堆', 850, {plate: 8, chip: 3, glass: 6, crystal: 2}, 3,
    '每块星晶可供满负荷运转 120 秒，最多输出 50 千瓦。',
    {supply: 50, fuel: {crystal: 6000}})
}

// A recipe is selected by output item ID. In auto mode start a new eligible
// recipe after each batch, allowing mixed production on a single machine.
const recipe = (out, qty, input, time) => ({out, qty, input, time})
export const recipes = {
  furnace: [
    recipe('iron', 1, {ore: 1}, 6),
    recipe('brick', 2, {stone: 2}, 5),
    recipe('coal', 1, {wood: 2}, 7),
    recipe('glass', 1, {sand: 2}, 5),
    recipe('bread', 1, {flour: 1}, 4)
  ],
  assembler: [
    recipe('gear', 1, {iron: 1}, 7),
    recipe('plank', 2, {wood: 1}, 4),
    recipe('flour', 1, {wheat: 1}, 3),
    recipe('chip', 1, {plate: 1, copper: 2, crystal: 1}, 10)
  ],
  smelter: [
    recipe('iron', 3, {ore: 2, coal: 1}, 6),
    recipe('glass', 3, {sand: 3, coal: 1}, 5)
  ],
  compressor: [
    recipe('plate', 1, {iron: 1}, 4),
    recipe('sand', 2, {stone: 1}, 3),
    recipe('crystal', 1, {coal: 5}, 18)
  ],
  refinery: [
    recipe('copper', 1, {ore: 2}, 6),
    recipe('crystal', 1, {coal: 2, glass: 1}, 10),
    recipe('glass', 2, {sand: 2}, 4)
  ],
  foundry: [
    recipe('gear', 3, {iron: 2, coal: 1}, 7),
    recipe('plate', 2, {ore: 2, coal: 1}, 6)
  ]
}

const items = ['wood', 'stone', 'coal', 'ore', 'copper', 'iron', 'gear', 'crystal',
  'plate', 'chip', 'glass', 'sand', 'brick', 'plank', 'flour', 'bread', 'wheat',
  'carrot', 'beet', 'potato', 'pumpkin', 'berry']
const dx = [0, 1, 0, -1], dz = [1, 0, -1, 0]
const adjacent = (m, dir) => (m.x + dx[dir]) + ',' + (m.z + dz[dir])
const emptyNet = () => ({supply: 0, demand: 0, storage: 0, capacity: 0})
const EPS = 1e-9
const INPUT = 16, OUTPUT = 24
// A .pcmod can set base yield to 100, plus one for the A trait. The last
// harvest starts with at most 23 items and is stored as an indivisible batch.
// The save still has to load after removing the local pack.
const HARVEST_LIMIT = OUTPUT - 1 + 100 + 1
const passThrough = def => def.store || def.belt
const count = inventory => Object.values(inventory).reduce((sum, n) => sum + n, 0)
const add = (inventory, id, n) => { inventory[id] = (inventory[id] || 0) + n }
function remove(inventory, id, n) {
  inventory[id] -= n
  if (!inventory[id]) delete inventory[id]
}

export function createMachine(id, x, z, dir = 0) {
  if (!Object.hasOwn(machines, id)) throw new RangeError('未知机器 ' + id)
  const def = machines[id]
  const m = {id, x, z, dir: dir & 3, input: {}, output: {}, progress: 0,
    powered: false, status: '待机', net: emptyNet()}
  if (recipes[id]) m.recipe = 'auto'
  if (id === 'battery') m.charge = 0
  if (def.fuel) m.fuel = 0
  return m
}

function activeRecipes(m) {
  const list = recipes[m.id] || []
  return !m.recipe || m.recipe === 'auto' ? list : list.filter(r => r.out === m.recipe)
}

export function accepts(m) {
  const def = machines[m.id]
  if (passThrough(def)) return [...items]
  if (def.fuel) return Object.keys(def.fuel)
  return [...new Set(activeRecipes(m).flatMap(r => Object.keys(r.input)))]
}

// Check the same capacities and recipes on import that are enforced by
// production. A manual recipe change can leave older ingredients in the bin.
export function validMachine(m) {
  const record = v => v && typeof v === 'object' && !Array.isArray(v)
  const integer = (v, max) => Number.isSafeInteger(v) && v >= 0 && v <= max
  const within = (v, max) => Number.isFinite(v) && v >= 0 && v <= max
  if (!record(m) || typeof m.id !== 'string' || !Object.hasOwn(machines, m.id) ||
      !Number.isSafeInteger(m.x) || !Number.isSafeInteger(m.z) || !integer(m.dir, 3) ||
      !within(m.progress, 1) || typeof m.powered !== 'boolean' ||
      typeof m.status !== 'string' || !/^[\p{Script=Han}\d /·]{1,32}$/u.test(m.status) ||
      !record(m.input) || !record(m.output) || !record(m.net)) return false
  if (!Object.keys(emptyNet()).every(k => within(m.net[k], Number.MAX_SAFE_INTEGER))) return false
  const def = machines[m.id], list = recipes[m.id]
  const inputs = passThrough(def) ? [] : accepts({id: m.id})
  if (!Object.entries(m.input).every(([id, n]) => inputs.includes(id) && integer(n, INPUT))) return false
  if (!Object.entries(m.output).every(([id, n]) => items.includes(id) && integer(n, 500) && n > 0)) return false
  const limit = passThrough(def) ? def.capacity : m.id === 'harvester' ? HARVEST_LIMIT : OUTPUT
  if (count(m.output) > limit || (m.inlet !== undefined && !integer(m.inlet, 3))) return false
  if (m.scan !== undefined && !integer(m.scan, field.length - 1)) return false
  if (m.recipe !== undefined && !(list && (m.recipe === 'auto' || list.some(r => r.out === m.recipe)))) return false
  if (m.current !== undefined && !list?.some(r => r.out === m.current)) return false
  if (m.nextRecipe !== undefined && !(list && integer(m.nextRecipe, list.length - 1))) return false
  if (m.id === 'battery' && !within(m.charge, def.capacity)) return false
  if (def.fuel && ((m.fuelCap !== undefined && !Object.values(def.fuel).includes(m.fuelCap)) ||
      !within(m.fuel, m.fuelCap || 0))) return false
  return true
}

// Separate ingredient slots prevent excess of one input from blocking the
// others. Conveyors and boxes have a shared limit and no separate input side.
function room(m, id) {
  const def = machines[m.id]
  if (passThrough(def)) return def.capacity - count(m.output)
  if (def.fuel ? Object.hasOwn(def.fuel, id) :
      activeRecipes(m).some(r => Object.hasOwn(r.input, id))) {
    return INPUT - (m.input[id] || 0)
  }
  return 0
}
function receive(m, id, n) {
  const def = machines[m.id]
  add(passThrough(def) ? m.output : m.input, id, n)
  if (def.belt) m.progress = 0
}

export function feed(m, inv, id, amount = 1) {
  if (!items.includes(id) || inv === m.input || inv === m.output) return 0
  const n = Math.floor(Math.min(inv[id] || 0, room(m, id), amount))
  if (!(n > 0)) return 0
  receive(m, id, n)
  inv[id] -= n
  return n
}

// Ingredients stay in the machine until a complete batch fits in its output.
// Taking everything also cancels unfinished work and returns those ingredients.
export function take(m, inv, all = false) {
  if (inv === m.input || inv === m.output) return 0
  let n = 0
  for (const bag of all ? [m.output, m.input] : [m.output]) {
    for (const [id, qty] of Object.entries(bag)) {
      add(inv, id, qty)
      n += qty
      delete bag[id]
    }
  }
  if (machines[m.id].belt || (all && recipes[m.id])) {
    m.progress = 0
    delete m.current
  }
  return n
}

function chooseRecipe(m, space) {
  const list = activeRecipes(m)
  const ready = r => Object.entries(r.input).every(([id, qty]) => m.input[id] >= qty)
  const current = list.find(r => r.out === m.current)
  if (current && ready(current)) {
    if (space >= current.qty) return current
    m.status = '成品已满'
    return null
  }
  m.progress = 0
  delete m.current
  m.status = '等待原料'
  for (let i = 0; i < list.length; i++) {
    const r = list[((m.nextRecipe || 0) + i) % list.length]
    if (!ready(r)) continue
    if (space >= r.qty) {
      m.current = r.out
      return r
    }
    m.status = '成品已满'
  }
  return null
}

// A plan is transient. It reserves electrical demand only for machines that
// have space and all ingredients for their next operation.
function plan(m, sun) {
  const def = machines[m.id]
  if (m.id === 'lamp') {
    m.status = '日间关闭'
    m.progress = 0
    return sun < .3 ? def : null
  }
  const space = OUTPUT - count(m.output)
  if (recipes[m.id]) return chooseRecipe(m, space)
  if (space < (m.id === 'deepMiner' ? 2 : 1)) {
    m.status = '成品已满'
    return null
  }
  return def
}

const field = []
for (let r = 1; r <= 2; r++) {
  for (let z = -r; z <= r; z++) for (let x = -r; x <= r; x++) {
    if (Math.max(Math.abs(x), Math.abs(z)) === r) field.push([x, z])
  }
}

function finish(m, work, api) {
  if (work.out) {
    for (const [id, qty] of Object.entries(work.input)) remove(m.input, id, qty)
    add(m.output, work.out, work.qty)
    m.nextRecipe = (recipes[m.id].indexOf(work) + 1) % recipes[m.id].length
    delete m.current
  } else if (m.id === 'sprinkler') {
    for (const [x, z] of field) api.water(m.x + x, m.z + z)
  } else if (m.id === 'harvester') {
    // A harvest is atomic, even if the last crop fills the bin with a bonus.
    for (let i = 0; i < field.length; i++) {
      const j = ((m.scan || 0) + i) % field.length
      const [x, z] = field[j]
      const yieldItems = api.harvest(m.x + x, m.z + z)
      if (!yieldItems) continue
      for (const [id, qty] of Object.entries(yieldItems)) add(m.output, id, qty)
      m.scan = (j + 1) % field.length
      m.status = '已收割'
      return
    }
    m.status = '等待成熟'
  } else {
    const mineral = api.mined?.(m.x, m.z) || 'ore'
    add(m.output, mineral, m.id === 'deepMiner' ? 2 : 1)
  }
}

const jobs = {miner: '采矿中', deepMiner: '钻探中', sprinkler: '灌溉中', harvester: '巡田中'}
function operate(m, work, fraction, dt, api) {
  m.powered = fraction > 0
  if (!m.powered) {
    m.status = '缺电'
    return
  }
  if (m.id === 'lamp') {
    m.progress = fraction
    m.status = '照明中'
    return
  }
  m.status = fraction < 1 - EPS ? '低功率运行' : (jobs[m.id] || '加工中')
  m.progress += dt * fraction / work.time
  if (m.progress >= 1 - EPS) {
    finish(m, work, api)
    m.progress = 0
  }
}

function burn(m, needed, dt) {
  const def = machines[m.id]
  const kind = Object.keys(def.fuel).find(id => m.input[id] > 0)
  if (needed > EPS && m.fuel <= EPS && kind) {
    m.fuel = m.fuelCap = def.fuel[kind]
    remove(m.input, kind, 1)
  }
  const available = m.fuel > EPS ? Math.min(def.supply, m.fuel / dt) : kind ? def.supply : 0
  const power = Math.min(available, Math.max(0, needed))
  m.fuel = Math.max(0, m.fuel - power * dt)
  m.progress = m.fuel / (m.fuelCap || 1)
  m.powered = power > 0
  m.status = power > 0 ? '发电中' : available > 0 ? '待机' : '缺少燃料'
  return {power, available}
}

// Dispatch sunlight first, then batteries, then fuel. All running machines
// on an undersupplied grid slow equally. No fuel is spent on idle machines.
function runNetwork(group, dt, sun, api) {
  const net = emptyNet()
  const tasks = [], batteries = [], engines = []
  for (const m of group) {
    m.net = net
    m.powered = false
    const def = machines[m.id]
    if (m.id === 'solar') {
      net.supply += def.supply * sun
      m.progress = sun
      m.powered = sun > 0
      m.status = sun > 0 ? '发电中' : '等待日照'
    } else if (m.id === 'battery') {
      batteries.push(m)
      net.capacity += def.capacity
    } else if (def.fuel) {
      engines.push(m)
    } else if (def.power) {
      const work = plan(m, sun)
      if (!work) continue
      net.demand += def.power
      tasks.push([m, work])
    }
  }
  let needed = net.demand - net.supply
  for (const m of batteries) {
    const {capacity, rate} = machines.battery
    const power = Math.max(-rate, (m.charge - capacity) / dt,
      Math.min(rate, m.charge / dt, needed))
    m.charge = Math.min(capacity, Math.max(0, m.charge - dt * power))
    needed -= power
    net.supply += Math.max(0, power)
    net.storage += m.charge
    m.progress = m.charge / capacity
    m.powered = Math.abs(power) > EPS
    m.status = power > EPS ? '放电中' : power < -EPS ? '充电中' : m.charge > EPS ? '待机' : '已放空'
  }
  for (const m of engines) {
    const {power, available} = burn(m, needed, dt)
    needed -= power
    net.supply += available
  }
  const fraction = net.demand === 0 ? 1 : Math.min(1, net.supply / net.demand)
  for (const [m, work] of tasks) operate(m, work, fraction, dt, api)
  for (const m of group) {
    if (m.id === 'cable') {
      m.powered = net.supply > 0
      m.status = m.powered ? '已通电' : '无电源'
    }
  }
  net.storage = Math.round(net.storage * 100) / 100
  net.supply = Math.round(net.supply * 100) / 100
}

// Snapshot the senders before moving anything. Empty space propagates from
// the end of a belt run toward its start, but no item travels twice per tick.
// Each destination rotates its preferred inlet, including after a save/load.
function transport(world, all, dt) {
  const incoming = new Map()
  for (const m of all) {
    const def = machines[m.id]
    if (def.store) continue
    if (def.belt) {
      if (!count(m.output)) {
        m.status = '等待来料'
        continue
      }
      m.progress = Math.min(1, m.progress + dt / def.time)
      if (m.progress < 1 - EPS) {
        m.status = '输送中'
        continue
      }
      m.progress = 1
    } else if (!count(m.output)) continue
    const target = world[adjacent(m, m.dir)]
    if (def.belt) m.status = target ? '出口堵塞' : '等待接驳'
    if (!target) continue
    if (def.belt && machines[target.id].belt && ((target.dir + 2) & 3) === m.dir) {
      m.status = '方向相反'
      continue
    }
    if (!incoming.has(target)) incoming.set(target, [])
    incoming.get(target)[m.dir] = m
  }

  const open = []
  for (const target of incoming.keys()) {
    if (!machines[target.id].belt || !count(target.output)) open.push(target)
  }
  for (const target of open) {
    const senders = incoming.get(target)
    for (let i = 0; i < 4; i++) {
      const dir = ((target.inlet || 0) + i) & 3
      const from = senders[dir]
      if (!from) continue
      const id = Object.keys(from.output).find(key => from.output[key] > 0 && room(target, key) > 0)
      if (!id) continue
      remove(from.output, id, 1)
      receive(target, id, 1)
      target.inlet = (dir + 1) & 3
      if (machines[target.id].belt) target.status = '输送中'
      if (machines[from.id].belt) {
        from.progress = 0
        from.status = '等待来料'
        if (incoming.has(from)) open.push(from)
      }
      break
    }
  }
  for (const m of all) {
    const def = machines[m.id]
    if (def.store) {
      const n = count(m.output)
      m.progress = n / def.capacity
      m.status = n < def.capacity ? '储存 ' + n + '/' + def.capacity : '箱子已满'
    }
  }
}

export function tickIndustry(state, dt, sun, api = {}) {
  if (!(dt > 0)) return
  const world = state.machines
  const all = Object.values(world)
  if (!all.length) return
  sun = Math.max(0, Math.min(1, sun))
  const seen = new Set()
  for (const start of all) {
    if (seen.has(start)) continue
    const group = [start]
    seen.add(start)
    for (const m of group) {
      for (let dir = 0; dir < 4; dir++) {
        const next = world[adjacent(m, dir)]
        if (!next || seen.has(next)) continue
        seen.add(next)
        group.push(next)
      }
    }
    runNetwork(group, dt, sun, api)
  }
  transport(world, all, dt)
}

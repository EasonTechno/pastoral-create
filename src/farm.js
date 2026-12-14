import { key, random, elev, bridge, feature, mineral, trees, terrain, inPlace, regions } from './world.js'
import { machines, createMachine, tickIndustry, take, validMachine } from './industry.js'
export const crops = {
  wheat: ['小麦', 8, 50, 2],
  carrot: ['胡萝卜', 13, 65, 2],
  potato: ['土豆', 11, 60, 3],
  beet: ['甜菜', 16, 80, 2],
  pumpkin: ['南瓜', 31, 110, 2],
  berry: ['星莓', 24, 94, 3],
}
export const items = {
  hoe: ['铜锄'],
  can: ['洒水壶'],
  axe: ['伐木斧'],
  pick: ['矿镐'],
  hand: ['空手'],
  wood: ['原木', 4],
  stone: ['岩石', 5],
  coal: ['煤炭', 9],
  ore: ['铁矿石', 8],
  iron: ['铁锭', 25],
  copper: ['赤铜', 15],
  gear: ['齿轮', 45],
  crystal: ['星晶', 64],
  plate: ['钢板', 48],
  chip: ['芯片', 120],
  glass: ['玻璃', 16],
  sand: ['细沙', 4],
  brick: ['红砖', 14],
  plank: ['木板', 3],
  flour: ['面粉', 21],
  bread: ['麦香面包', 54],
  grass: ['草方块', 3],
  fence: ['木篱笆', 3],
  rocket: ['星际飞船', 2200],
  ...crops,
}
for (const id in machines) items[id] = [machines[id].name, machines[id].price]
export const techNames = ['基础工艺', '冶金学', '智能制造', '恒星能源']
export const goals = [
  ['丰收的第一步', '收获 3 株成熟作物', 'harvest', 3, 60, '点击金黄的小麦即可收割。靠近后也可以按 F。'],
  ['播下希望', '播种 5 次', 'plant', 5, 75, '点击空田播种。工具栏里的种子袋可以切换作物。'],
  ['雨露均沾', '亲手浇水 4 次', 'water', 4, 65, '选中水壶，点击刚种下的作物。湿润的土壤会变深。'],
  ['开张大吉', '出售 8 件货物', 'sell', 8, 85, '打开集市，选择出售。每日的行情都会变化。'],
  ['开拓者', '采集 5 次资源', 'mine', 5, 105, '点树木或矿石采集。用矿镐可以向下挖掘。'],
  ['新生代', '完成一次杂交选育', 'breed', 1, 130, '收割两株同种作物，在育种室中选择亲本。'],
  ['机械之心', '放置 3 台机器或传送带', 'build', 3, 150, '在工坊制作或在集市买入机器，选中后点击空地。'],
  ['老练的商人', '交付 2 笔订单', 'order', 2, 180, '去集市查看每日订单，备足货物后整单交付。'],
  ['群星来客', '抵达另一颗星球', 'travel', 1, 520, '学习恒星能源并制造星际飞船，前往星图启航。'],
]
export const crafts = {
  plank: [{ wood: 1 }, 2],
  fence: [{ plank: 2 }, 2],
  brick: [{ stone: 2, coal: 1 }, 1],
  glass: [{ sand: 2, coal: 1 }, 1],
  iron: [{ ore: 2, coal: 1 }, 1],
  gear: [{ iron: 1, copper: 1 }, 1],
  plate: [{ iron: 2 }, 1, 1],
  chip: [{ copper: 2, glass: 1, crystal: 1 }, 1, 2],
  flour: [{ wheat: 2 }, 1],
  bread: [{ flour: 2 }, 1],
  rocket: [{ plate: 5, gear: 5, chip: 3, crystal: 4 }, 1, 3],
}
for (const [id, m] of Object.entries(machines)) crafts[id] = [m.cost, 1, m.tech]
export const seedOf = (id) => 'seed_' + id
export const imageOf = (id) => id?.split('_').at(-1) || 'seed'
export const nameOf = (id) => (id?.startsWith('seed_') ? items[id.slice(5)][0] + '种子' : items[id]?.[0] || '物品')
export const stage = (p) => Math.min(3, Math.floor(p.growth * 3))
export const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v))
export const has = (s, cost, n = 1) => Object.entries(cost).every(([id, v]) => (s.inv[id] || 0) >= v * n)
export const gain = (s, items, n = 1) => {
  for (const [id, v] of Object.entries(items)) s.inv[id] = (s.inv[id] || 0) + v * n
}
const letter = ['A', 'B', 'C']
export const geneName = (g) =>
  g
    .map((v, i) => (v ? letter[i] : letter[i].toLowerCase()) + (v === 2 ? letter[i] : letter[i].toLowerCase()))
    .join(' ')
export const geneInfo = (g) => [g[0] ? '丰产' : '普通', g[1] ? '早熟' : '常速', g[2] ? '喜水' : '耐旱'].join(' · ')
export const wild = () => letter.map(() => Math.floor(Math.random() * 3))
export const cross = (a, b) => a.map((v, i) => Number(Math.random() < v / 2) + Number(Math.random() < b[i] / 2))
export const weather = (s) => (s.day % 5 === 3 ? 'rain' : s.day % 4 === 2 ? 'cloud' : 'sun')
export const daylight = (s) => clamp(Math.sin((Math.PI * (s.hour - 5.4)) / 13.2) * 1.75)
export const hot = (s, id) => Object.keys(crops)[(s.day + 1) % 6] === id
export function cost(s, id, buy = false) {
  if (typeof id !== 'string') return 0
  if (id.startsWith('seed_')) return Object.hasOwn(crops, id.slice(5)) ? Math.ceil(crops[id.slice(5)][1] * 0.52) : 0
  if (!Object.hasOwn(items, id) || !items[id][1]) return 0
  const price = items[id][1]
  if (machines[id]) return Math.ceil(price * (buy ? 1 : 0.58))
  let f = crops[id] ? (hot(s, id) ? 1.5 : 0.85 + random(s.day, id.length, id.charCodeAt(0)) * 0.35) : 1
  return Math.max(1, Math.round(price * f * (buy ? 1.7 : 1)))
}
export function orders(s) {
  return ['莉露的餐车', '北岸面包房', '探险队'].map((who, i) => {
    const id =
      i === 1
        ? ['bread', 'flour', 'wheat'][s.day % 3]
        : i === 2
          ? ['gear', 'wood', 'iron', 'stone'][s.day % 4]
          : Object.keys(crops)[(s.day - 1) % 6]
    const n = i === 0 ? 7 : i === 1 ? 3 : id === 'wood' ? 8 : 4
    return { who, id, n, reward: Math.ceil(cost(s, id) * n * 1.72), done: !!s.orders[i] }
  })
}
const landscape = () => ({ edits: {}, plots: {}, machines: {}, props: {} })
function plot(id, growth = 0, genes = wild(), wet = 0) {
  return { id, genes, growth, wet }
}
export function newGame() {
  const s = {
    v: 2,
    ...landscape(),
    planet: 0,
    worlds: {},
    day: 1,
    hour: 8,
    money: 360,
    xp: 0,
    level: 1,
    tech: 0,
    quest: 0,
    stats: {},
    orders: {},
    inv: {
      hoe: 1,
      can: 1,
      axe: 1,
      pick: 1,
      wood: 14,
      stone: 10,
      ore: 6,
      coal: 6,
      copper: 4,
      grass: 10,
      belt: 3,
      chest: 1,
      sprinkler: 1,
    },
    player: { x: 0, z: 1, face: 0.27 },
    seed: 'wheat',
    bank: {},
    strains: {},
    dir: 0,
    settings: { volume: 0.48, music: true, quality: 'auto', motion: true, showQuest: true },
    log: [],
  }
  for (const id in crops) {
    s.inv[seedOf(id)] = id === 'wheat' ? 16 : 6
    s.bank[id] = []
    s.strains[id] = []
  }
  for (let z = -1; z <= 3; z++) {
    for (let x = -6; x <= -2; x++)
      s.plots[key(x, z)] = plot(z === 3 && x <= -4 ? 'beet' : 'wheat', x === -2 && z > 1 ? 0.48 : 1)
    for (let x = 2; x <= 5; x++)
      s.plots[key(x, z)] = plot(z <= 0 ? 'pumpkin' : x < 4 ? 'carrot' : 'potato', z === 3 ? 0.55 : 1)
  }
  for (let x = -6; x < -3; x++) s.plots[key(x, -4)] = plot('berry', 1)
  for (const [id, x, z, d] of [
    ['solar', 1, -7, 0],
    ['miner', 1, -6, 1],
    ['belt', 2, -6, 1],
    ['furnace', 3, -6, 1],
    ['belt', 4, -6, 1],
    ['chest', 5, -6, 1],
  ]) {
    s.machines[key(x, z)] = createMachine(id, x, z, d)
  }
  return s
}
const record = (v) => v && typeof v === 'object' && !Array.isArray(v)
const integer = (v, min = 0, max = Number.MAX_SAFE_INTEGER) => Number.isSafeInteger(v) && v >= min && v <= max
const bounded = (v, min, max) => Number.isFinite(v) && v >= min && v <= max
const coordinate = (v) => bounded(v, -2147483648, 2147483647)
const validKey = (k) => {
  const [x, z] = k.split(',').map(Number)
  return Number.isInteger(x) && Number.isInteger(z) && coordinate(x) && coordinate(z) && key(x, z) === k
}
const validGene = (g) => Array.isArray(g) && g.length === 3 && g.every((x) => integer(x, 0, 2))
const isCrop = (id) => typeof id === 'string' && Object.hasOwn(crops, id)
const validBlock = (id) => [null, 'sand', 'grass', 'path', 'stone', 'plank', 'brick', 'glass'].includes(id)
const deposits = ['ore', 'coal', 'stone', 'copper', 'crystal']
const mapOf = (v, test) => record(v) && Object.entries(v).every(([k, value]) => test(k, value))

function validateWorld(w) {
  if (!record(w)) throw Error('星球记录有误')
  for (const set of [w.machines, w.props, w.edits, w.plots]) {
    if (!record(set) || !Object.keys(set).every(validKey)) throw Error('坐标记录有误')
  }
  for (const [k, m] of Object.entries(w.machines)) {
    if (!validMachine(m) || k !== key(m.x, m.z) || w.props[k] || w.plots[k]) throw Error('机器记录有误')
  }
  for (const [k, id] of Object.entries(w.props)) {
    if (id !== 'fence' || w.plots[k]) throw Error('设施记录有误')
  }
  for (const e of Object.values(w.edits)) {
    if (
      !record(e) ||
      !integer(e.h, -3, 17) ||
      !validBlock(e.type) ||
      (e.deposit !== undefined && !deposits.includes(e.deposit)) ||
      (e.stack !== undefined && (!Array.isArray(e.stack) || e.stack.length > 20 || !e.stack.every(validBlock)))
    ) {
      throw Error('地形记录有误')
    }
  }
  for (const p of Object.values(w.plots)) {
    if (
      !record(p) ||
      !bounded(p.wet, 0, 80) ||
      (p.id !== undefined && (!isCrop(p.id) || !validGene(p.genes) || !bounded(p.growth, 0, 1)))
    ) {
      throw Error('作物记录有误')
    }
  }
}

export function validate(s) {
  if (
    !record(s) ||
    s.v !== 2 ||
    !record(s.player) ||
    !coordinate(s.player.x) ||
    !coordinate(s.player.z) ||
    !Number.isFinite(s.player.face) ||
    !integer(s.planet, 0, regions.length - 1) ||
    !integer(s.dir, 0, 3) ||
    !integer(s.day, 1) ||
    !bounded(s.hour, 0, 24) ||
    s.hour >= 24 ||
    !integer(s.money) ||
    !integer(s.level, 1) ||
    !integer(s.xp) ||
    s.xp >= s.level * 65 ||
    !integer(s.quest, 0, goals.length) ||
    !integer(s.tech, 0, techNames.length - 1) ||
    !isCrop(s.seed)
  )
    throw Error('存档格式不正确')
  const cfg = s.settings
  if (
    !record(cfg) ||
    !bounded(cfg.volume, 0, 1) ||
    !['auto', 'low', 'high'].includes(cfg.quality) ||
    ![cfg.music, cfg.motion, cfg.showQuest].every((x) => typeof x === 'boolean')
  )
    throw Error('游戏设置有误')
  if (
    !mapOf(s.orders, (k, v) => ['0', '1', '2'].includes(k) && typeof v === 'boolean') ||
    !mapOf(s.stats, (k, v) => /^[a-zA-Z]+$/.test(k) && integer(v)) ||
    !Array.isArray(s.log) ||
    !s.log.every((v) => typeof v === 'string' && !/[<>&"']/u.test(v))
  ) {
    throw Error('游戏记录有误')
  }
  if (
    !mapOf(
      s.inv,
      (id, n) => integer(n) && (Object.hasOwn(items, id) || (id.startsWith('seed_') && isCrop(id.slice(5)))),
    )
  ) {
    throw Error('背包数据有误')
  }
  for (const bank of [s.bank, s.strains]) {
    if (!record(bank) || !Object.keys(bank).every(isCrop)) throw Error('育种记录有误')
    for (const id in crops) if (!Array.isArray(bank[id]) || !bank[id].every(validGene)) throw Error('育种记录有误')
  }
  validateWorld(s)
  if (!record(s.worlds)) throw Error('星图记录有误')
  for (const [id, w] of Object.entries(s.worlds)) {
    if (
      !Object.hasOwn(regions, id) ||
      id === 'length' ||
      Number(id) === s.planet ||
      !record(w) ||
      !Object.keys(w).every((k) => ['machines', 'edits', 'props', 'plots'].includes(k))
    )
      throw Error('星图记录有误')
    validateWorld(w)
  }
  return s
}
export class Farm {
  constructor(state, notify = () => {}, dirty = () => {}) {
    this.s = state
    this.notify = notify
    this.dirty = dirty
    this.acc = 0
  }
  stat(id, n = 1, xp = 3) {
    const s = this.s
    s.stats[id] = (s.stats[id] || 0) + n
    s.xp += xp
    while (s.xp >= s.level * 65) {
      s.xp -= s.level * 65
      s.level++
      s.money += 40
      this.notify('农庄升至 ' + s.level + ' 级  ·  +40 星币', 'reward')
    }
  }
  fail(msg) {
    this.notify(msg, 'error')
    return false
  }
  next(hour = 0) {
    const s = this.s
    s.hour = hour
    s.day++
    s.orders = {}
    this.notify(
      '第 ' + s.day + ' 天  ·  ' + { sun: '晴朗', cloud: '多云', rain: '阵雨' }[weather(s)] + '，集市订单已更新',
      'day',
    )
  }
  tick(dt) {
    if (!Number.isFinite(dt) || dt <= 0) return
    this.acc += dt
    while (this.acc >= 0.2 - 1e-9) {
      this.acc = Math.max(0, this.acc - 0.2)
      this.step(0.2)
    }
  }
  step(t) {
    const s = this.s
    s.hour += t / 29
    if (s.hour >= 24) this.next(s.hour - 24)
    const rain = weather(s) === 'rain'
    for (const [k, p] of Object.entries(s.plots)) {
      if (rain && p.wet <= 0) {
        p.wet = 80
        this.dirty(k)
      }
      if (!p.id || p.growth >= 1) continue
      const prev = stage(p),
        wet = p.wet > 0
      p.growth = clamp(
        p.growth + (t * (wet ? 1.65 : p.genes[2] === 0 ? 1 : 0.54) * (p.genes[1] ? 1.24 : 1)) / crops[p.id][2],
      )
      if (wet) p.wet = Math.max(0, p.wet - t)
      if (prev !== stage(p) || wet !== !!p.wet) this.dirty(k)
    }
    tickIndustry(s, t, daylight(s) * (rain ? 0.55 : 1), {
      water: (x, z) => this.water(key(x, z), true),
      harvest: (x, z) => this.harvest(key(x, z), true),
      mined: (x, z) => s.edits[key(x, z)]?.deposit || (s.planet === 2 ? 'crystal' : null),
    })
  }
  sleep() {
    const s = this.s
    // Rest advances plant time, not production. No offline duplication of stock.
    for (const [k, p] of Object.entries(s.plots))
      if (p.id) {
        p.growth = 1
        p.wet = 0
        this.dirty(k)
      }
    if (s.hour >= 6) this.next(6)
    else {
      s.hour = 6
      this.notify('早安 · 已休息到清晨', 'day')
    }
  }
  harvest(k, auto = false) {
    const s = this.s,
      p = s.plots[k]
    if (!p?.id || p.growth < 1) return null
    const id = p.id,
      n = crops[id][3] + Number(p.genes[0] > 0)
    const result = { [id]: n }
    s.bank[id].unshift(p.genes)
    s.bank[id].length = Math.min(8, s.bank[id].length)
    if (auto) s.plots[k] = plot(id, 0, p.genes, p.wet)
    else {
      const seeds = 1 + Number(Math.random() < 0.18)
      gain(s, { [seedOf(id)]: seeds })
      gain(s, result)
      s.plots[k] = { wet: p.wet }
      this.notify(nameOf(id) + ' +' + n + '　种子 +' + seeds, 'harvest', k, id)
    }
    this.stat('harvest')
    this.dirty(k)
    return result
  }
  water(k, auto = false) {
    const p = this.s.plots[k]
    if (!p || p.wet > 0) return false
    p.wet = 80
    this.dirty(k)
    if (!auto) {
      this.stat('water')
      this.notify('已浇水 · 生长加快', 'water', k, 'water')
    }
    return true
  }
  breed(id, a, b) {
    const s = this.s
    if (!isCrop(id) || !integer(a) || !integer(b) || a === b || !s.bank[id][a] || !s.bank[id][b])
      return this.fail('请选择两个不同的亲本')
    if (s.money < 12) return this.fail('选育需要 12 星币')
    const g = cross(s.bank[id][a], s.bank[id][b])
    s.strains[id].unshift(g, g, g)
    s.money -= 12
    s.seed = id
    this.stat('breed', 1, 15)
    this.notify('育成 3 粒种子 · ' + geneName(g), 'reward')
    return g
  }
  claim() {
    const s = this.s,
      q = goals[s.quest]
    if (!q || !(s.stats[q[2]] >= q[3])) return false
    s.money += q[4]
    s.quest++
    this.stat('quest', 1, 20)
    this.notify('目标完成 · +' + q[4] + ' 星币', 'reward')
    return true
  }
  trade(id, n, buy) {
    const s = this.s,
      v = cost(s, id, buy) * n
    if (!integer(n, 1) || !integer(v, 1) || id === 'rocket' || (id.startsWith('seed_') && !buy)) return false
    if (buy && s.money < v) return this.fail('星币不足')
    if (buy && machines[id]?.tech > s.tech) return this.fail('请先研究对应科技')
    if (!buy && !has(s, { [id]: n })) return this.fail('库存不足')
    s.money += buy ? -v : v
    gain(s, { [id]: n }, buy ? 1 : -1)
    if (!buy) this.stat('sell', n, Math.min(n, 12))
    this.notify((buy ? '买入 ' : '售出 ') + nameOf(id) + ' ×' + n + '　' + (buy ? '−' : '+') + v + ' 星币', 'sell')
    return true
  }
  order(i) {
    if (!integer(i, 0, 2)) return false
    const s = this.s,
      o = orders(s)[i]
    if (!o || o.done || !has(s, { [o.id]: o.n })) return this.fail('货物还没备齐')
    s.orders[i] = true
    s.money += o.reward
    s.inv[o.id] -= o.n
    this.stat('order', 1, 22)
    this.notify('已交付 · +' + o.reward + ' 星币', 'reward')
    return true
  }
  craft(id) {
    if (typeof id !== 'string' || !Object.hasOwn(crafts, id)) return false
    const s = this.s,
      [cost, n, tech = 0] = crafts[id]
    if (tech > s.tech) return this.fail('尚未解锁该科技')
    if (!has(s, cost)) return this.fail('材料不足，去集市看看吧')
    gain(s, cost, -1)
    gain(s, { [id]: n })
    this.stat('craft', 1, 6)
    this.notify(nameOf(id) + ' +' + n, 'craft')
    return true
  }
  research() {
    const s = this.s,
      price = [120, 260, 540][s.tech]
    if (!price || s.money < price) return this.fail('研究经费不足')
    s.money -= price
    s.tech++
    this.stat('research', 1, 30)
    this.notify('已解锁 · ' + techNames[s.tech], 'reward')
    return true
  }
  travel(n) {
    const s = this.s
    if (!integer(n, 0, regions.length - 1)) return this.fail('未知的目的地')
    if (n !== 0 && !s.inv.rocket) return this.fail('请先在工坊制造星际飞船')
    if (n !== s.planet) {
      s.worlds[s.planet] = { plots: s.plots, edits: s.edits, machines: s.machines, props: s.props }
      const destination = s.worlds[n] || landscape()
      for (const k of ['plots', 'edits', 'machines', 'props']) s[k] = destination[k]
      delete s.worlds[n]
      s.planet = n
      if (n) this.stat('travel', 1, 45)
    }
    s.player = { x: 0, z: 1, face: 0.27 }
    this.notify('抵达 · ' + regions[n], 'day')
    this.dirty('*')
    return true
  }
  act(x, z, tool, secondary = false) {
    if (!Number.isInteger(x) || !Number.isInteger(z) || !coordinate(x) || !coordinate(z)) return false
    const s = this.s,
      k = key(x, z),
      m = s.machines[k],
      p = s.plots[k],
      f = feature(s, x, z),
      h = elev(s, x, z),
      prop = s.props[k]
    const ok = (msg, fx, id) => {
      this.notify(msg, fx, k, id)
      this.dirty(k)
      return true
    }
    if (secondary) tool = 'pick'
    if (m) {
      if (tool !== 'pick') return { menu: 'machine', k }
      take(m, s.inv, true)
      gain(s, { [m.id]: 1 })
      delete s.machines[k]
      return ok('已回收 ' + nameOf(m.id), 'remove', m.id)
    }
    if (prop) {
      delete s.props[k]
      gain(s, { [prop]: 1 })
      return ok('已收起 ' + nameOf(prop), 'remove', prop)
    }
    const building = inPlace(s, x, z)
    if (building) return { menu: { market: 'market', mill: 'craft', cottage: 'home' }[building.id] }
    if (bridge(s, x, z)) return this.fail('桥面需要保持畅通')
    if (f === 'sign') return { menu: 'help' }
    if (f === 'post' || f === 'rail') return this.fail('农舍设施 · 换一块地试试')
    if (f) {
      const isTree = trees.includes(f),
        id = isTree ? 'wood' : f,
        n = isTree ? 6 : id === 'crystal' ? 2 : 4
      s.edits[k] = { h, type: terrain(s, x, z) }
      if (deposits.includes(id)) s.edits[k].deposit = id
      gain(s, { [id]: n })
      this.stat('mine', 1, 6)
      return ok(nameOf(id) + ' +' + n, isTree ? 'chop' : 'mine', id)
    }
    if (p) {
      if (p.id && p.growth >= 1) {
        this.harvest(k)
        return true
      }
      if (tool === 'pick') {
        if (p.id) gain(s, { [seedOf(p.id)]: 1 })
        delete s.plots[k]
        return ok(p.id ? '已回收种子' : '已平整土地', 'remove', 'grass')
      }
      if (tool === 'can' || p.id) {
        if (this.water(k)) return true
        return this.fail(
          p.id ? nameOf(p.id) + ' · 成长 ' + Math.floor(p.growth * 100) + '% · 土壤湿润' : '土地已湿润，可以播种',
        )
      }
      const id = s.seed
      if (s.strains[id].length === 0 && !s.inv[seedOf(id)]) return { menu: 'seed' }
      const genes = s.strains[id].shift()
      if (!genes) s.inv[seedOf(id)]--
      s.plots[k] = plot(id, 0, genes || wild(), p.wet)
      this.stat('plant')
      return ok('播下' + nameOf(id) + (genes ? ' · 优选种' : '种子'), 'plant', id)
    }
    if (tool === 'pick') {
      if (h <= -3 || (h < 0 && !s.edits[k])) return this.fail('已抵达基岩或水面')
      const id = s.edits[k]?.type || mineral(s, x, z, h)
      const stack = s.edits[k]?.stack || []
      const below = stack.pop()
      s.edits[k] = { ...s.edits[k], h: h - 1, stack, type: below || null }
      const drop = id === 'path' ? 'sand' : id
      gain(s, { [drop]: 1 })
      this.stat('mine')
      return ok(nameOf(drop) + ' +1', 'mine', drop)
    }
    if (['grass', 'stone', 'plank', 'brick', 'glass', 'sand'].includes(tool)) {
      if (!s.inv[tool]) return this.fail('没有这种方块了')
      if (h >= 17) return this.fail('已达建造上限')
      const stack = s.edits[k]?.stack || []
      stack.push(s.edits[k]?.type || null)
      s.edits[k] = { ...s.edits[k], h: h + 1, type: tool, stack }
      s.inv[tool]--
      this.stat('block')
      return ok('放置' + nameOf(tool), 'build', tool)
    }
    if (h < 0 && !s.edits[k]) return this.fail('水面上需要先铺方块')
    if (Object.hasOwn(machines, tool) || tool === 'fence') {
      if (!s.inv[tool]) return this.fail('库存不足，请前往工坊制作')
      if (Math.round(s.player.x) === x && Math.round(s.player.z) === z) return this.fail('脚下不能放置设备')
      if (tool === 'fence') s.props[k] = tool
      else s.machines[k] = createMachine(tool, x, z, s.dir)
      s.inv[tool]--
      this.stat('build', 1, 8)
      return ok('已放置 ' + nameOf(tool), 'build', tool)
    }
    if (tool === 'can') return this.fail('先用铜锄开垦农田')
    if (tool === 'axe') return this.fail('点击树干可采集原木')
    if (!['sand', 'grass', 'path'].includes(terrain(s, x, z))) return this.fail('请在松软的土地上开垦')
    s.plots[k] = { wet: 0 }
    this.stat('hoe')
    return ok('农田已开垦 · 再点播种', 'hoe', 'grass')
  }
}

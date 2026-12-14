import { icon } from './icons.js'
import { imageOf, goals, weather, daylight, nameOf, seedOf } from './farm.js'
import { feature, elev, key, regions, inPlace, path, trees } from './world.js'
import { machines } from './industry.js'

export const label = {
  bag: '背包',
  craft: '工坊',
  market: '集市',
  book: '手记',
  settings: '设置',
  map: '星图',
  breed: '育种',
  seed: '选择种子',
  machine: '设备',
  help: '玩法指南',
  home: '农舍',
  tech: '研究',
  cloud: '云存档',
  pack: '自定义',
}
export const pic = {
  bag: 'bag',
  market: 'cart',
  craft: 'hammer',
  book: 'book',
  settings: 'gear',
  seed: 'seed',
  machine: 'factory',
  home: 'home',
  breed: 'flask',
  map: 'map',
  help: 'book',
  tech: 'chip',
  cloud: 'cloud',
  pack: 'grass',
}
export const button = (a, txt, cls = '', more = '') =>
  '<button type="button" data-a="' + a + '" class="' + cls + '" ' + more + '>' + txt + '</button>'
export const link = (a, n = 24, txt = label[a]) => button('open:' + a, icon(pic[a], n) + txt)
export const priceTag = (n) => '<span class="price">' + icon('coin', 21) + n + '</span>'
const two = (n) => String(Math.floor(n)).padStart(2, '0')
export const clock = (s) => two(s.hour) + ':' + two((s.hour * 60) % 60)
const dirs = ['南', '东', '北', '西']
export const dirName = (i) => dirs[i]
export const placeable = (id) =>
  !!machines[id] || ['grass', 'stone', 'brick', 'plank', 'glass', 'fence', 'sand'].includes(id)
export const get = (id) => document.getElementById(id)
export const mobile = () => matchMedia('(pointer: coarse), (max-width: 800px), (max-height: 500px)').matches

export class HUD {
  constructor(app) {
    this.app = app
    this.bar = ['hoe', 'can', 'seed', 'pick', 'axe', 'grass', 'belt', 'chest']
    this.selected = 0
    get('hud').innerHTML = `
    <div id="status">${button('open:home', '<span id="skyicon"></span><span class="almanac"><span id="date"></span><b id="time"></b></span>', 'plaque', 'aria-label="农舍与时间"')}
    ${button('open:market', icon('coin', 29) + '<b id="money"></b>', 'balance', 'aria-label="集市"')}</div>
    <div class="rightTop">${['bag', 'craft', 'market', 'book', 'settings'].map((a, i) => button('open:' + a, icon(pic[a], 34), 'plaque shortcut', 'title="' + label[a] + '  ' + ['Tab', 'T', 'M', 'J', 'Esc'][i] + '" aria-label="' + label[a] + '"')).join('')}</div>
    <button class="objective" data-a="open:book" id="goal"></button>
    <div id="tools"><span id="toolname"></span><div id="slots"></div>
    <div id="tips"><kbd>WASD</kbd> 移动 <i></i> 拖动视角 <i></i> <kbd>F</kbd> 互动 <i></i> <kbd>V</kbd> 视角</div></div>
    <button id="radar" data-a="open:map" title="星图  G" aria-label="星图"><canvas id="minimap" width="144" height="144"></canvas><span id="north">N</span><b id="region"></b></button>
    <div id="mobile"><div id="joystick"><span id="knob"></span></div>
    ${button('interact', icon('hand', 35) + '<em id="verb">互动</em>', 'touchAction', 'aria-label="互动"')}
    ${button('jump', '<svg width="22" height="22" viewBox="0 0 22 22"><path d="M3 12L11 4L19 12M11 4V19" fill="none" stroke="#fff1c6" stroke-width="4"/></svg>', 'jump', 'aria-label="跳跃"')}
    ${button('view', icon('map', 24), 'touchView', 'aria-label="切换视角"')}</div>
    <div id="reticle" hidden>+</div><div id="hover" hidden></div>`
    this.mini = get('minimap').getContext('2d')
    this.refresh()
  }
  get tool() {
    return this.bar[this.selected]
  }
  select(i, click = false) {
    const a = this.app
    if (this.bar[i] === 'seed' && click && i === this.selected) {
      a.open('seed')
      return
    }
    this.selected = i
    a.fx.play('click')
    this.refresh(true)
  }
  equip(id) {
    if (id.startsWith('seed_')) {
      this.app.s.seed = imageOf(id)
      id = 'seed'
    }
    if (!this.bar.includes(id)) this.bar[7] = id
    this.selected = this.bar.indexOf(id)
    this.app.close()
    this.refresh(true)
  }
  refresh(show = false) {
    const { s, view } = this.app
    view.equip(this.tool)
    const w = weather(s) === 'rain' ? 'rain' : daylight(s) < 0.2 ? 'moon' : weather(s)
    const stamp = JSON.stringify([
      s.inv,
      s.money,
      s.quest,
      s.stats,
      s.seed,
      s.strains[s.seed].length,
      s.dir,
      s.day,
      w,
      s.planet,
      this.selected,
      this.bar,
      s.settings.showQuest,
    ])
    get('reticle').hidden = view.mode !== 1
    get('time').textContent = clock(s)
    if (stamp !== this.stamp) {
      this.stamp = stamp
      get('money').textContent = s.money.toLocaleString('en-US')
      get('date').textContent = '第 ' + s.day + ' 天'
      get('skyicon').innerHTML = icon(w, 42)
      get('region').textContent = regions[s.planet]
      const g = goals[s.quest],
        goal = get('goal'),
        n = g ? Math.min(g[3], s.stats[g[2]] || 0) : 0
      goal.hidden = !s.settings.showQuest
      const ready = g && n === g[3]
      goal.classList.toggle('ready', !!ready)
      goal.innerHTML =
        icon(g ? (ready ? 'star' : 'book') : 'trophy', 32) +
        '<span><b>' +
        (g ? (ready ? '领取奖励' : g[0]) : '星际农场主') +
        '</b><small>' +
        (g ? (ready ? '目标已达成' : g[1]) : '已完成全部目标') +
        '</small></span>' +
        (g ? '<strong>' + n + '/' + g[3] + '</strong>' : '')
      get('slots').innerHTML = this.bar
        .map((id, i) => {
          let seed = id === 'seed',
            num = seed
              ? (s.inv[seedOf(s.seed)] || 0) + s.strains[s.seed].length
              : placeable(id)
                ? s.inv[id] || 0
                : null
          const name = seed ? nameOf(s.seed) + '种子 · 再点切换' : nameOf(id)
          return button(
            'slot:' + i,
            '<small>' +
              (i + 1) +
              '</small>' +
              icon(id, 40) +
              (seed ? '<span class="seedHint">' + icon(s.seed, 21) + '</span>' : '') +
              (num !== null ? '<b>' + num + '</b>' : ''),
            'slot' + (i === this.selected ? ' chosen' : '') + (num === 0 ? ' empty' : ''),
            'aria-label="' + name + '" aria-pressed="' + (i === this.selected) + '" title="' + name + '"',
          )
        })
        .join('')
    }
    const id = this.tool
    if (show || machines[id]) {
      const tip = get('toolname')
      const html =
        id === 'seed'
          ? nameOf(s.seed) + '种子 · 再点切换'
          : nameOf(id) + (machines[id] ? '　' + button('rotate', '朝' + dirs[s.dir] + ' ↻') : '')
      if (this.lastTip !== html) {
        tip.innerHTML = html
        this.lastTip = html
      }
      tip.classList.add('reveal')
      clearTimeout(this.tipTimer)
      if (!machines[id]) this.tipTimer = setTimeout(() => tip.classList.remove('reveal'), 1450)
    }
  }
  radar() {
    if (mobile()) return
    const { s, view } = this.app,
      p = s.player,
      c = this.mini
    c.save()
    c.translate(72, 72)
    c.rotate(view.yaw)
    for (let i = -15; i <= 15; i++)
      for (let j = -15; j <= 15; j++) {
        if (i * i + j * j > 225) continue
        let x = i + Math.round(p.x),
          z = j + Math.round(p.z),
          k = key(x, z),
          h = elev(s, x, z)
        c.fillStyle = inPlace(s, x, z)
          ? '#bb6435'
          : s.machines[k]
            ? '#495557'
            : s.plots[k]
              ? '#e9a941'
              : h < 0
                ? '#51b7c9'
                : path(s, x, z)
                  ? '#f5d193'
                  : trees.includes(feature(s, x, z, h))
                    ? '#448353'
                    : h > 1
                      ? '#87a651'
                      : '#a5c55e'
        c.fillRect(i * 5 - 2.5, j * 5 - 2.5, 5.6, 5.6)
      }
    c.rotate(-view.yaw)
    c.rotate(view.yaw - p.face)
    c.beginPath()
    c.moveTo(0, 12)
    c.lineTo(-9, -9)
    c.lineTo(0, -6)
    c.lineTo(9, -9)
    c.closePath()
    c.strokeStyle = '#603336'
    c.lineWidth = 4
    c.stroke()
    c.fillStyle = '#fff8dd'
    c.fill()
    c.restore()
    get('north').style.transform = 'rotate(' + view.yaw + 'rad) translateY(-52px) rotate(' + -view.yaw + 'rad)'
  }
}

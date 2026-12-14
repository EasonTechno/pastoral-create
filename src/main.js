import { newGame, validate, Farm, crops, daylight } from './farm.js'
import { View } from './scene.js'
import { HUD, get } from './hud.js'
import { Panels } from './panels.js'
import { Controls } from './input.js'
import { Soundscape } from './sound.js'
import { icon, customIcons } from './icons.js'
import { readPack } from './packs.js'
import { setColors } from './grove.js'

const slot = 'pc.valley.2',
  backup = slot + '.backup',
  defaults = structuredClone(crops)
function readSlot(k) {
  const data = localStorage.getItem(k)
  return data ? validate(JSON.parse(data)) : null
}
export class Game {
  constructor() {
    this.fx = new Soundscape()
    let warning = ''
    try {
      this.s = readSlot(slot) || newGame()
    } catch {
      this.s = newGame()
      this.protect = true
      warning = '本机存档无法读取，自动保存已暂停。请在设置中恢复备份或导入存档。'
    }
    this.applyPack()
    this.view = new View(get('world'), this.s)
    this.farm = new Farm(this.s, this.notify, (k) => {
      this.view.dirty(k)
      this.mapDirty = true
    })
    this.hud = new HUD(this)
    this.panels = new Panels(this)
    this.input = new Controls(this)
    this.configure()
    this.hud.radar()
    this.view.frame(0)
    get('boot').hidden = true
    if (warning) this.notify(warning, 'error')
    addEventListener('resize', () => {
      this.view.resize()
      this.hud.radar()
    })
    addEventListener('pagehide', () => this.save())
    document.addEventListener('visibilitychange', () => {
      this.input.clear()
      this.last = performance.now()
      if (document.hidden) this.save()
    })
    get('world').addEventListener('webglcontextlost', (e) => {
      e.preventDefault()
      this.save()
      this.notify('画面恢复中…', 'error')
    })
    get('world').addEventListener('webglcontextrestored', () => this.view.reset(this.s))
    this.last = performance.now()
    this.lastDraw = this.last
    this.sim = 0
    this.autosave = 0
    this.uiTimer = 0
    this.frames = 0
    this.timer = 0
    requestAnimationFrame(this.frame)
  }
  applyPack() {
    const pack = readPack()
    setColors(pack.colors)
    customIcons(pack.icons)
    for (const [id, c] of Object.entries(crops)) {
      let o = pack.crops[id] || {}
      for (const [i, k] of ['name', 'price', 'seconds', 'yield'].entries()) c[i] = o[k] ?? defaults[id][i]
    }
    if (this.view) {
      this.view.reset(this.s)
      this.hud.stamp = null
      this.hud.refresh()
    }
  }
  configure() {
    const o = this.s.settings
    this.fx.setVolume(o.volume)
    this.fx.setMusic(o.music)
    this.view.cache = ''
    this.view.resize()
    this.hud.refresh()
  }
  notify = (txt, kind = 'click', k = null, id = null) => {
    this.fx.play(kind)
    if (k) this.view.burst(k, kind)
    const root = get('notices'),
      el = document.createElement('div')
    el.className = 'toast ' + kind
    if (id || kind === 'reward') el.innerHTML = icon(id || 'star', 24)
    el.append(document.createTextNode(txt))
    root.append(el)
    while (root.childNodes.length > 3) root.firstChild.remove()
    setTimeout(() => el.remove(), 1750)
  }
  save() {
    if (this.protect) {
      if (this.panels?.name === 'settings') this.notify('自动保存已暂停，请先导出或恢复进度', 'error')
      return false
    }
    try {
      localStorage.setItem(slot, JSON.stringify(this.s))
      this.failed = false
      return true
    } catch {
      if (!this.failed) this.notify('本机存储不可用，请在设置中导出进度', 'error')
      this.failed = true
      return false
    }
  }
  load(data) {
    const s = validate(structuredClone(data))
    try {
      const old = localStorage.getItem(slot)
      if (old) localStorage.setItem(backup, old)
    } catch {
      this.notify('无法创建备份，请先导出进度', 'error')
      return
    }
    this.protect = false
    this.s = this.farm.s = s
    this.farm.acc = 0
    this.hud.bar[7] = 'chest'
    this.hud.selected = 0
    this.resetCamera()
    this.view.reset(s)
    this.configure()
    this.close()
    this.hud.radar()
    this.notify('农庄已就绪', 'day')
  }
  replace(cmd) {
    try {
      const s = cmd === 'new' ? newGame() : readSlot(backup)
      if (!s) return this.notify('还没有本地备份', 'error')
      if (
        confirm(
          cmd === 'new' ? '新建农庄将替换当前进度。会保留一份本地备份，继续吗？' : '确定用备份替换当前进度吗？',
        )
      )
        this.load(s)
    } catch {
      this.notify('无法读取备份', 'error')
    }
  }
  async read(file) {
    try {
      if (file.size > 10485760) throw Error()
      const data = validate(JSON.parse(await file.text()))
      if (confirm('导入第 ' + data.day + ' 天的农庄？当前进度将转为本地备份。')) this.load(data)
    } catch {
      this.notify('存档无法读取或版本不兼容', 'error')
    }
  }
  download() {
    const a = document.createElement('a')
    a.href = URL.createObjectURL(new Blob([JSON.stringify(this.s)], { type: 'application/json' }))
    a.download = 'pastoral-day-' + this.s.day + '.json'
    a.click()
    setTimeout(() => URL.revokeObjectURL(a.href), 10000)
  }
  open(name, k) {
    this.panels.open(name, k)
  }
  close() {
    this.panels.close()
  }
  resetCamera() {
    Object.assign(this.view, { mode: 0, pitch: 0.155, zoom: 12.15, yaw: 0.215 })
  }
  cameraMode() {
    const v = this.view
    v.mode = (v.mode + 2) % 3
    v.pitch = v.mode === 1 ? 0.32 : 0.155
    this.notify(['跟随视角', '第一人称', '俯视建造'][v.mode])
    this.hud.refresh()
  }
  frame = (now) => {
    const dt = Math.min(0.25, Math.max(0, (now - this.last) / 1000))
    this.last = now
    if (!document.hidden) {
      const menu = this.panels.name
      if (!menu || menu === 'machine') {
        this.sim += dt
        while (this.sim >= 0.05) {
          this.farm.tick(0.05)
          this.sim -= 0.05
        }
        if (!menu) this.input.update(Math.min(0.097, dt))
        this.uiTimer += dt
        this.autosave += dt
        if (this.uiTimer >= 0.32) {
          this.uiTimer = 0
          this.fx.setNight(1 - daylight(this.s))
          this.hud.refresh()
          if (this.view.moving || this.mapDirty || this.lastYaw !== this.view.yaw) {
            this.hud.radar()
            this.lastYaw = this.view.yaw
            this.mapDirty = false
          }
          if (menu === 'machine' && get('process'))
            get('process').innerHTML = this.panels.status(this.s.machines[this.panels.key])
        }
        if (this.autosave >= 12) {
          this.save()
          this.autosave = 0
        }
        const quality = this.s.settings.quality
        if (!menu || now - this.lastDraw > 170) {
          this.view.frame(Math.min(0.25, Math.max(0, (now - this.lastDraw) / 1000)))
          this.lastDraw = now
          if (quality === 'auto' && !menu) {
            this.frames++
            this.timer += dt
            if (this.timer > 3) {
              const rate = this.frames / this.timer,
                v = this.view
              if (rate < 31 && v.ratio > 0.72) {
                v.ratio = Math.max(0.7, v.ratio - 0.15)
                v.resize()
              } else if (rate > 55 && v.ratio < 1) {
                v.ratio = Math.min(1, v.ratio + 0.06)
                v.resize()
              }
              this.frames = 0
              this.timer = 0
            }
          }
        }
      }
    }
    requestAnimationFrame(this.frame)
  }
}
try {
  new Game()
  if (location.protocol !== 'file:' && 'serviceWorker' in navigator)
    navigator.serviceWorker.register('./sw.js').catch(() => {})
} catch (e) {
  console.error(e)
  get('boot').innerHTML =
    '<div class="bootMark">发条农庄</div><div>画面未能启动，请检查浏览器是否支持 WebGL 2。</div><button>重新载入</button>'
  get('boot').querySelector('button').onclick = () => location.reload()
}

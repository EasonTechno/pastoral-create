import { get, mobile } from './hud.js'
import { clamp, nameOf } from './farm.js'
import { key, feature, trees, elev } from './world.js'
const menus = {
  Tab: 'bag',
  KeyB: 'breed',
  KeyJ: 'book',
  KeyU: 'tech',
  KeyT: 'craft',
  KeyM: 'market',
  KeyG: 'map',
  KeyH: 'help',
  KeyI: 'bag',
  KeyP: 'settings',
}
const distance = (a, b) => Math.hypot(a.x - b.x, a.z - b.z)
export class Controls {
  constructor(app) {
    this.a = app
    this.canvas = get('world')
    this.pointers = new Map()
    this.clear()
    addEventListener('pointerdown', () => app.fx.unlock(), { passive: true, capture: true })
    addEventListener('keydown', (e) => this.key(e))
    addEventListener('keyup', (e) => this.keys.delete(e.code))
    addEventListener('blur', () => this.clear())
    const c = this.canvas
    c.addEventListener('contextmenu', (e) => e.preventDefault())
    c.addEventListener('pointerdown', (e) => {
      c.setPointerCapture(e.pointerId)
      this.pointers.set(e.pointerId, {
        x: e.clientX,
        y: e.clientY,
        startX: e.clientX,
        startY: e.clientY,
        drag: false,
      })
      if (this.pointers.size > 1) for (const p of this.pointers.values()) p.drag = true
    })
    c.addEventListener('pointermove', (e) => this.drag(e))
    c.addEventListener('pointerleave', () => {
      this.hover = null
    })
    c.addEventListener('pointercancel', (e) => this.pointers.delete(e.pointerId))
    c.addEventListener('pointerup', (e) => {
      const p = this.pointers.get(e.pointerId)
      this.pointers.delete(e.pointerId)
      if (!p || p.drag || Math.hypot(e.clientX - p.startX, e.clientY - p.startY) > 7) return
      const target = app.view.mode === 1 ? this.aim() : app.view.pick(e.clientX, e.clientY)
      if (target) this.act(target, e.button === 2)
      else if (e.pointerType === 'touch') this.hover = null
    })
    c.addEventListener(
      'wheel',
      (e) => {
        e.preventDefault()
        app.view.zoom = clamp(app.view.zoom * Math.exp(e.deltaY * 0.001), 4.2, 23)
      },
      { passive: false },
    )
    const stick = get('joystick')
    const direction = (e) => {
      const r = stick.getBoundingClientRect(),
        x = e.clientX - r.left - r.width / 2,
        z = e.clientY - r.top - r.height / 2,
        d = Math.max(r.width * 0.32, Math.hypot(x, z))
      this.x = x / d
      this.z = z / d
      get('knob').style.transform = 'translate(' + this.x * r.width * 0.29 + 'px,' + this.z * r.width * 0.29 + 'px)'
    }
    stick.addEventListener('pointerdown', (e) => {
      stick.setPointerCapture(e.pointerId)
      this.joy = e.pointerId
      direction(e)
    })
    stick.addEventListener('pointermove', (e) => {
      if (this.joy === e.pointerId) direction(e)
    })
    stick.addEventListener('lostpointercapture', (e) => {
      if (this.joy === e.pointerId) this.zero()
    })
    document.addEventListener('click', (e) => {
      const b = e.target.closest('[data-a]')
      if (!b) {
        if (e.target === get('overlay')) app.close()
        return
      }
      if (b.disabled) return
      app.fx.play('click')
      app.panels.handle(...b.dataset.a.split(':'))
      app.hud.refresh()
    })
    document.addEventListener('input', (e) => {
      if (e.target.id === 'volume') {
        app.s.settings.volume = +e.target.value / 100
        app.fx.setVolume(app.s.settings.volume)
      }
    })
    document.addEventListener('change', (e) => {
      if (e.target.id === 'saveInput' && e.target.files.length) app.read(e.target.files[0])
    })
  }
  zero() {
    this.joy = null
    this.x = this.z = 0
    get('knob').style.transform = 'none'
  }
  clear() {
    this.keys = new Set()
    this.zero()
    this.pointers.clear()
    this.jump = false
    this.hover = null
    this.a.view.focus = null
    get('hover').hidden = true
  }
  key(e) {
    const a = this.a,
      k = e.code
    if (e.ctrlKey || e.metaKey || e.altKey || e.isComposing) return
    if (k === 'Tab' && a.panels.name === 'bag') {
      e.preventDefault()
      a.close()
      return
    }
    if (k === 'Escape') {
      e.preventDefault()
      a.panels.name ? a.close() : a.open('settings')
      return
    }
    if (['TEXTAREA', 'INPUT', 'SELECT'].includes(e.target.tagName)) return
    if (a.panels.name) {
      if (!e.repeat && menus[k] && k !== 'Tab') a.panels.name === menus[k] ? a.close() : a.open(menus[k])
      return
    }
    e.preventDefault()
    if (e.repeat) return
    a.fx.unlock()
    this.keys.add(k)
    if (menus[k]) return a.open(menus[k])
    if (/^Digit[1-8]$/.test(k)) a.hud.select(+k[5] - 1, true)
    if (k === 'Space') this.jump = true
    if (k === 'KeyV') a.cameraMode()
    if (k === 'KeyR') a.panels.handle('rotate')
    if (k === 'KeyF' || k === 'Enter') this.interact()
  }
  drag(e) {
    const v = this.a.view,
      p = this.pointers.get(e.pointerId)
    if (!p) {
      if (e.pointerType === 'mouse') this.hover = [e.clientX, e.clientY]
      return
    }
    const dx = e.clientX - p.x,
      dy = e.clientY - p.y
    if (Math.hypot(e.clientX - p.startX, e.clientY - p.startY) > 5) p.drag = true
    if (!p.drag) return
    this.hover = null
    if (this.pointers.size > 1) {
      const q = Array.from(this.pointers.values()).find((r) => r !== p)
      const d0 = Math.hypot(q.x - p.x, q.y - p.y),
        d1 = Math.hypot(q.x - e.clientX, q.y - e.clientY)
      if (d0 > 4 && d1 > 4) v.zoom = clamp((v.zoom * d0) / d1, 4.2, 23)
    } else {
      v.yaw -= dx * 0.005
      if (v.mode !== 2) v.pitch = clamp(v.pitch - dy * 0.004, v.mode === 1 ? -1.32 : 0.045, 1.37)
    }
    p.x = e.clientX
    p.y = e.clientY
  }
  aim() {
    return this.a.view.pick(innerWidth / 2, innerHeight / 2)
  }
  nearby() {
    const a = this.a,
      s = a.s,
      p = s.player,
      id = a.hud.tool
    let best = -Infinity,
      choice = null
    for (let i = -3; i <= 3; i++)
      for (let j = -3; j <= 3; j++) {
        let x = Math.round(p.x) + i,
          z = Math.round(p.z) + j,
          k = key(x, z),
          d = Math.hypot(x - p.x, z - p.z)
        if (d < 0.46 || d > 3.25) continue
        const farm = s.plots[k],
          f = feature(s, x, z)
        let dot = ((x - p.x) * Math.sin(p.face) + (z - p.z) * Math.cos(p.face)) / d
        const weight =
          id === 'can'
            ? farm && !farm.wet && farm.growth !== 1
              ? 9
              : 0
            : id === 'seed'
              ? farm && !farm.id
                ? 10
                : 0
              : id === 'axe'
                ? trees.includes(f)
                  ? 10
                  : 0
                : id === 'pick'
                  ? f
                    ? 8
                    : 0
                  : id === 'hoe'
                    ? farm?.growth >= 1
                      ? 9
                      : farm && !farm.id
                        ? 6
                        : s.machines[k]
                          ? 5
                          : farm && !farm.wet
                            ? 4
                            : f
                              ? 2
                              : 0
                    : !f && !s.machines[k] && !farm
                      ? 6
                      : 0
        const score = weight + dot * 0.84 - d
        if (score > best) {
          best = score
          choice = { x, z, k, y: elev(s, x, z) }
        }
      }
    return choice
  }
  interact() {
    const t = this.a.view.mode === 1 ? this.aim() : this.nearby()
    if (t) this.act(t, false)
  }
  act(t, secondary) {
    const a = this.a,
      p = a.s.player
    if (distance(t, p) > 16) return a.notify('走近一些再操作', 'error')
    if (t.place) {
      a.open({ market: 'market', mill: 'craft', cottage: 'home' }[t.place.id])
      return
    }
    p.face = Math.atan2(t.x - p.x, t.z - p.z)
    const result = a.farm.act(t.x, t.z, a.hud.tool, secondary)
    if (result?.menu) a.open(result.menu, result.k)
    a.hud.refresh()
    a.mapDirty = true
  }
  hint(t) {
    if (!t) return ''
    if (t.place) return t.place.name
    const { s, hud } = this.a,
      m = s.machines[t.k],
      p = s.plots[t.k],
      f = feature(s, t.x, t.z)
    if (m) return hud.tool === 'pick' ? '回收 ' + nameOf(m.id) : nameOf(m.id) + ' · ' + m.status
    if (p?.id)
      return p.growth >= 1
        ? '收获 ' + nameOf(p.id)
        : hud.tool === 'pick'
          ? '回收种子'
          : !p.wet
            ? '浇水 · ' + nameOf(p.id)
            : nameOf(p.id) + ' ' + Math.round(p.growth * 100) + '%'
    if (p) return hud.tool === 'pick' ? '平整土地' : hud.tool === 'can' ? '浇水' : '播种 ' + nameOf(s.seed)
    if (trees.includes(f)) return '伐木'
    if (f) return f === 'sign' ? '玩法指南' : ['post', 'rail'].includes(f) ? '' : '采集 ' + nameOf(f)
    return hud.tool === 'pick'
      ? '挖掘'
      : ['hoe', 'seed'].includes(hud.tool)
        ? '开垦'
        : hud.tool === 'can' || hud.tool === 'axe'
          ? ''
          : '放置 ' + nameOf(hud.tool)
  }
  update(dt) {
    const { view: v, fx } = this.a,
      k = (code) => +this.keys.has(code)
    const x = k('KeyD') - k('KeyA') + k('ArrowRight') - k('ArrowLeft') + this.x
    const z = k('KeyS') - k('KeyW') + k('ArrowDown') - k('ArrowUp') + this.z
    v.yaw += (k('KeyQ') - k('KeyE')) * dt * 1.84
    if (this.jump && v.velocity === 0) fx.play('jump')
    v.move(x, z, dt, this.jump, k('ShiftLeft') || k('ShiftRight'))
    this.jump = false
    if (v.moving && v.time - (this.lastStep || 0) > 0.37) {
      fx.play('step')
      this.lastStep = v.time
    }
    const t = v.mode === 1 ? this.aim() : this.hover ? v.pick(...this.hover) : null
    v.focus = t && distance(t, this.a.s.player) < 16 ? t : null
    const tip = get('hover'),
      label = v.focus ? this.hint(v.focus) : ''
    tip.hidden = !(label && this.hover && v.mode !== 1 && !mobile())
    if (!tip.hidden) {
      tip.textContent = label
      tip.style.left = clamp(this.hover[0], 95, innerWidth - 95) + 'px'
      tip.style.top = Math.max(76, this.hover[1] - 15) + 'px'
    }
    if (mobile() && (!this.labelTime || v.time - this.labelTime > 0.12)) {
      this.labelTime = v.time
      const text = this.hint(v.mode === 1 ? t : this.nearby()).split(/[ ·]/)[0]
      get('verb').textContent = text && text.length <= 4 ? text : '互动'
    }
  }
}

import * as T from '../vendor/three.module.min.js'
import { key, elev, feature, trees, floorAt, random, places, solid, fixed, bridge } from './world.js'
import { gear } from './gear.js'
import { farmer, pet, machine } from './life.js'
import { column } from './grove.js'
import { machines } from './industry.js'
import { cottage, mill, market, bridge as buildBridge, blades } from './homestead.js'
import { clamp, weather, daylight } from './farm.js'
import { createSky } from './sky.js'

const cube = new T.BoxGeometry(1, 1, 1),
  shades = []
for (let i = 0; i < 24; i++) {
  const a = cube.attributes.position.getY(i) > 0.1 ? 1 : 0.78
  shades.push(a, a, a)
}
cube.setAttribute('color', new T.Float32BufferAttribute(shades, 3))
const matte = new T.MeshLambertMaterial({ vertexColors: true })
const pool = new T.MeshPhongMaterial({ vertexColors: true, shininess: 47, specular: 0x6cdeda })
const matrix = new T.Matrix4(),
  quat = new T.Quaternion(),
  rot = new T.Euler(),
  orient = new T.Quaternion(),
  vec = new T.Vector3(),
  sz = new T.Vector3(),
  up = new T.Vector3(0, 1, 0)
const colors = new Map()
function tint(c) {
  if (!colors.has(c)) colors.set(c, new T.Color(c))
  return colors.get(c)
}
class Boxes {
  constructor() {
    this.ms = []
    this.cs = []
  }
  add = (x, y, z, w, h, d, color, rz = 0, ry = 0, rx = 0, dir = 0) => {
    quat.setFromEuler(rot.set(rx, ry, rz, 'YXZ'))
    if (dir) quat.premultiply(orient.setFromAxisAngle(up, (dir * Math.PI) / 2))
    matrix.compose(vec.set(x, y, z), quat, sz.set(w, h, d)).toArray(this.ms, this.ms.length)
    tint(color).toArray(this.cs, this.cs.length)
  }
  mesh(parent, shadow = true, mat = matte) {
    const n = this.cs.length / 3
    if (!n) return
    const obj = new T.InstancedMesh(cube, mat, n)
    obj.instanceMatrix.array.set(this.ms)
    obj.instanceColor = new T.InstancedBufferAttribute(new Float32Array(this.cs), 3)
    obj.castShadow = shadow
    obj.receiveShadow = true
    parent.add(obj)
    return obj
  }
}
function model(parent, fn, x = 0, y = 0, z = 0) {
  const boxes = new Boxes()
  fn(boxes.add)
  const m = boxes.mesh(parent)
  m.position.set(x, y, z)
  return m
}
function discard(group) {
  group.traverse((o) => {
    if (o.isInstancedMesh) o.dispose()
  })
  group.removeFromParent()
}
const CH = 8
export class View {
  constructor(canvas, s) {
    const gl = new T.WebGLRenderer({
      canvas,
      antialias: true,
      alpha: false,
      powerPreference: 'high-performance',
      preserveDrawingBuffer: false,
    })
    gl.shadowMap.enabled = true
    gl.shadowMap.type = T.PCFShadowMap
    const scene = new T.Scene(),
      cam = new T.PerspectiveCamera(44, 1, 0.06, 160)
    scene.background = new T.Color('#bceaf2')
    scene.fog = new T.FogExp2('#bceaf2', 0.028)
    const sun = new T.DirectionalLight(0xffedce, 2.05),
      ambient = new T.HemisphereLight(0xfffaff, 0xffdbbe, 1.72)
    scene.add(sun, sun.target, ambient)
    sun.castShadow = true
    Object.assign(sun.shadow.camera, { left: -17, right: 17, top: 17, bottom: -17, near: 0.5, far: 78 })
    sun.shadow.camera.updateProjectionMatrix()
    sun.shadow.mapSize.setScalar(matchMedia('(pointer:coarse)').matches ? 1024 : 2048)
    sun.shadow.bias = -0.00022
    sun.shadow.normalBias = 0.019
    sun.shadow.radius = 2
    Object.assign(this, {
      gl,
      scene,
      cam,
      sun,
      ambient,
      sky: createSky(scene, 0.135),
      s,
      yaw: 0.215,
      pitch: 0.155,
      zoom: 12.15,
      mode: 0,
      ground: 0,
      velocity: 0,
      chunks: new Map(),
      interact: 0,
      walk: 0,
      time: 0,
      particles: [],
      water: [],
      pointer: new T.Raycaster(),
      cache: '',
      moving: false,
      ratio: 1,
      focus: null,
      loading: [],
      lastShadow: 0,
    })
    this.buildObjects()
    this.equip('hoe')
    this.reset(s)
    this.resize()
  }
  equip(id) {
    if (this.equipped === id) return
    this.equipped = id
    if (this.preview) discard(this.preview)
    this.preview = null
    if (machines[id]) {
      this.preview = model(this.scene, (b) => machine(b, id))
      this.preview.material = this.ghost
      this.preview.castShadow = false
      this.preview.visible = false
    }
    if (this.held) discard(this.held)
    this.held = model(this.parts[2], (b) => gear(b, id))
    this.held.position.set(-0.02, -0.365, 0.1)
    this.held.rotation.set(0.95, 0, 0.72)
    if (this.handItem) discard(this.handItem)
    this.handItem = model(this.hand, (b) => gear(b, id))
    this.handItem.castShadow = false
  }
  buildObjects() {
    const { scene } = this
    this.ghost = new T.MeshLambertMaterial({ transparent: true, opacity: 0.49, depthWrite: false })
    const home = (this.home = new T.Group())
    scene.add(home)
    this.houses = [cottage, mill, market].map((fn, i) => model(home, fn, places[i].x, 0, places[i].z))
    this.blades = model(home, blades, 4, 5.1, -9.6)
    model(home, buildBridge, 9.5, 0, -4)
    this.pets = [
      ['chick', 1.26, 2.32],
      ['chick', 1.26, 2.98],
      ['cat', -1.35, -1],
      ['sheep', -3.6, 6.6],
      ['cow', -5.3, 7.8],
      ['chick', 0.15, -3.2],
    ].map(([id, x, z]) => ({ id, x, z, obj: model(home, (b) => pet(b, id)) }))
    const hero = (this.hero = new T.Group())
    scene.add(hero)
    this.parts = ['body', 'leftArm', 'rightArm', 'leftLeg', 'rightLeg'].map((id, i) => {
      const joint = new T.Group()
      hero.add(joint)
      const x = i ? (i % 2 ? 1 : -1) * (i <= 2 ? 0.329 : 0.129) : 0,
        y = i ? (i <= 2 ? 0.735 : 0.352) : 0
      joint.position.set(x, y, 0)
      model(joint, (b) => farmer(b, id), -x, -y, 0)
      return joint
    })
    this.hand = new T.Group()
    this.cam.add(this.hand)
    scene.add(this.cam)
    const sleeve = model(this.hand, (b) => {
      b(0.005, -0.065, 0.16, 0.174, 0.162, 0.32, '#ffc796', 0, 0.16, 0.29)
      b(0.015, -0.04, 0.14, 0.199, 0.188, 0.108, '#a55633', 0, 0.16, 0.29)
      b(0.015, -0.033, 0.14, 0.203, 0.194, 0.04, '#ffa43b', 0, 0.16, 0.29)
      b(0, 0, 0, 0.177, 0.156, 0.16, '#ffc78a')
      b(-0.082, 0.063, 0.028, 0.103, 0.088, 0.107, '#e59761')
      b(0.04, -0.129, 0.298, 0.213, 0.204, 0.15, '#fff2c2', 0, 0.16, 0.29)
    })
    sleeve.castShadow = false
    const cursor = (this.cursor = new T.Group())
    scene.add(cursor)
    const border = (fn) => {
      for (let j = 0; j < 4; j++) {
        const a = j % 2 ? 1 : -1,
          b = j < 2 ? -1 : 1
        fn(a * 0.376, 0.012, b * 0.49, 0.28, 0.036, 0.052, '#fff5ae')
        fn(a * 0.49, 0.012, b * 0.376, 0.052, 0.036, 0.28, '#fff5ae')
      }
    }
    this.edges = model(cursor, border)
    this.edges.material = new T.MeshBasicMaterial()
    const mat = new T.MeshBasicMaterial({ color: '#f8ff9b', transparent: true, opacity: 0.16, depthWrite: false })
    const plane = new T.Mesh(cube, mat)
    plane.scale.set(1, 0.022, 1)
    cursor.add(plane)
    cursor.visible = false
    const shadow = (this.shadow = new T.Mesh(
      new T.CircleGeometry(0.405, 16),
      new T.MeshBasicMaterial({ color: 0x33213a, transparent: true, opacity: 0.22, depthWrite: false }),
    ))
    shadow.rotation.x = -Math.PI / 2
    scene.add(shadow)
    this.bits = new T.InstancedMesh(cube, new T.MeshBasicMaterial(), 512)
    this.bits.frustumCulled = false
    scene.add(this.bits)
    // Additive halos and baked light pools keep the number of dynamic lights bounded.
    const pixels = document.createElement('canvas')
    pixels.width = pixels.height = 96
    const context = pixels.getContext('2d'),
      glare = context.createRadialGradient(48, 48, 0, 48, 48, 48)
    for (const [r, color] of [
      [0, '#fff9cd'],
      [0.12, '#ffe082d9'],
      [0.28, '#ff9b4260'],
      [0.55, '#ff7a2426'],
      [1, '#ff470000'],
    ])
      glare.addColorStop(r, color)
    context.fillStyle = glare
    context.fillRect(0, 0, 96, 96)
    const tex = new T.CanvasTexture(pixels)
    tex.colorSpace = T.SRGBColorSpace
    const optics = { map: tex, transparent: true, blending: T.AdditiveBlending, depthWrite: false }
    this.halo = new T.SpriteMaterial(optics)
    this.spill = new T.MeshBasicMaterial(optics)
    this.lights = []
    const disc = new T.PlaneGeometry(1, 1)
    for (let i = 0; i < 30; i++) {
      const glow = new T.Sprite(this.halo),
        ground = new T.Mesh(disc, this.spill)
      ground.rotation.x = -Math.PI / 2
      ground.scale.set(5.2, 5.2, 1)
      scene.add(glow, ground)
      this.lights.push({ glow, ground })
    }
    this.lanterns = Object.entries(fixed)
      .filter(([, id]) => id === 'post')
      .map(([k]) => k.split(',').map(Number))
    this.canopy = new T.PointLight(0xffb559, 0, 8, 1.7)
    this.canopy.position.set(1.2, 2.7, -7.4)
    scene.add(this.canopy)
    this.glow = new T.PointLight(0xffb04e, 0, 8, 1.5)
    scene.add(this.glow)
    this.houseLight = new T.PointLight(0xffaa3b, 0, 9, 1.5)
    this.houseLight.position.set(-6, 2, -3)
    scene.add(this.houseLight)
    this.cargo = new T.InstancedMesh(cube, matte, 150)
    this.cargo.frustumCulled = false
    scene.add(this.cargo)
  }
  reset(s) {
    this.s = s
    this.home.visible = s.planet === 0
    this.ground = floorAt(s, Math.round(s.player.x), Math.round(s.player.z))
    this.velocity = 0
    this.focus = null
    for (const g of this.chunks.values()) discard(g)
    this.chunks.clear()
    this.cache = ''
    this.loading = []
    this.particles.length = 0
    this.stream(true)
    this.camera()
  }
  resize() {
    const w = innerWidth,
      h = innerHeight,
      ratio =
        this.s.settings.quality === 'low'
          ? 0.85
          : this.s.settings.quality === 'high'
            ? Math.min(devicePixelRatio, 2)
            : Math.min(devicePixelRatio, 1.65, Math.max(0.82, 1600 / w)) * this.ratio
    this.gl.setPixelRatio(ratio)
    this.gl.setSize(w, h, false)
    this.cam.aspect = w / h
    this.cam.updateProjectionMatrix()
    this.gl.shadowMap.enabled = this.s.settings.quality !== 'low'
    this.gl.shadowMap.autoUpdate = false
    this.gl.shadowMap.needsUpdate = true
    this.camera()
  }
  chunk(a, b, high) {
    const idx = key(a, b),
      old = this.chunks.get(idx)
    if (old) discard(old)
    const g = new T.Group(),
      ground = new Boxes(),
      decor = new Boxes(),
      water = new Boxes()
    const batch = {
      tree: (fn, x, h, z) => {
        model(g, fn, x, h, z).userData.tree = true
      },
      ground: ground.add,
      decor: decor.add,
      water: water.add,
      orient: (x, y, z, i, dx, dy, dz, w, h, d, col, rz, ry, rx) => {
        decor.add(x + [dx, dz, -dx, -dz][i], y + dy, z + [dz, -dx, -dz, dx][i], w, h, d, col, rz, ry, rx, i)
      },
    }
    for (let x = a * CH; x < (a + 1) * CH; x++)
      for (let z = b * CH; z < (b + 1) * CH; z++) column(batch, this.s, x, z, high)
    ground.mesh(g, high)
    decor.mesh(g, high)
    g.userData.water = water.mesh(g, false, pool)
    g.userData.high = high
    this.scene.add(g)
    this.chunks.set(idx, g)
  }
  stream(initial = false) {
    let { x, z } = this.s.player
    const a = Math.floor(x / CH),
      b = Math.floor(z / CH),
      id = key(a, b),
      radius = this.s.settings.quality === 'low' ? 4 : 6
    if (id !== this.cache) {
      this.cache = id
      const keep = new Set()
      this.loading = []
      for (let dx = -radius; dx <= radius; dx++)
        for (let dz = -radius; dz <= radius; dz++) {
          const d = Math.hypot(dx, dz)
          if (d > radius + 0.5) continue
          const k = key(a + dx, b + dz),
            high = d < 2.65
          keep.add(k)
          if (this.chunks.get(k)?.userData.high !== high) this.loading.push([a + dx, b + dz, high, d])
        }
      this.loading.sort((e, f) => e[3] - f[3])
      for (const [k, g] of this.chunks)
        if (!keep.has(k)) {
          discard(g)
          this.chunks.delete(k)
        }
    }
    let n = initial ? 200 : 3
    while (n-- && this.loading.length) this.chunk(...this.loading.shift())
  }
  dirty(k) {
    if (k === '*') return this.reset(this.s)
    const [x, z] = k.split(',').map(Number),
      a = Math.floor(x / CH),
      b = Math.floor(z / CH)
    const id = key(a, b)
    if (this.chunks.has(id)) this.chunks.get(id).userData.dirty = true
    for (const [dx, dz] of [
      [1, 0],
      [0, 1],
      [-1, 0],
      [0, -1],
    ]) {
      const g = this.chunks.get(key(Math.floor((x + dx) / CH), Math.floor((z + dz) / CH)))
      if (g) g.userData.dirty = true
    }
  }
  camera() {
    const { cam, yaw, s, ground, mode } = this,
      p = s.player
    const first = mode === 1
    const angle = first ? this.pitch : mode === 2 ? 0.93 : this.pitch
    const radius = first ? 0 : this.zoom * (cam.aspect < 0.9 ? 1.27 : 1)
    let d = radius * Math.cos(angle),
      x = Math.sin(yaw),
      z = Math.cos(yaw)
    const y = ground + (first ? 1.38 : 1.86)
    // Raise the chase camera over hills or towers placed behind the farmer.
    let extra = 0
    for (let offset = 0.85; offset <= d + 0.3; offset += 0.42) {
      const top = elev(s, Math.round(p.x + x * offset), Math.round(p.z + z * offset))
      extra = Math.max(extra, ((top + 0.53 - y - offset * Math.tan(angle)) * d) / offset)
    }
    cam.position.set(p.x + x * d, y + radius * Math.sin(angle) + extra, p.z + z * d)
    cam.rotation.order = 'YXZ'
    cam.rotation.set(extra > 0 ? -Math.atan2(cam.position.y - y, d) : -angle, yaw, 0)
    cam.fov = first ? 72 : cam.aspect < 0.94 ? 51 : 44
    cam.updateProjectionMatrix()
    cam.updateMatrixWorld()
    this.hero.visible = !first
    this.hand.visible = first
    for (const g of this.chunks.values())
      if (g.userData.high)
        for (const obj of g.children)
          if (obj.userData.tree) {
            const dx = obj.position.x - p.x,
              dz = obj.position.z - p.z,
              l = dx * x + dz * z
            obj.visible =
              first ||
              l < 0 ||
              l > d + 2.7 ||
              Math.abs(dx * z - dz * x) > 2.5 ||
              y + l * Math.tan(angle) > obj.position.y + 5.7
          }
    // Hide large scenery only when it obstructs the player.
    for (let i = 0; i < 3; i++) {
      const a = places[i],
        dx = a.x - p.x,
        dz = a.z - p.z,
        along = dx * x + dz * z
      this.houses[i].visible =
        first ||
        along < 0 ||
        along > d + 2 ||
        Math.abs(dx * z - dz * x) > a.w + 0.5 ||
        y + along * Math.tan(angle) > [5, 7.5, 3.2][i]
    }
    this.blades.visible = this.houses[1].visible
  }
  pick(clientX, clientY) {
    const { s, cam, pointer } = this
    pointer.setFromCamera({ x: (clientX / innerWidth) * 2 - 1, y: 1 - (clientY / innerHeight) * 2 }, cam)
    const { origin: o, direction: d } = pointer.ray
    // Traverse the voxel grid in world space, including the visible tops of crops and machines.
    let prev = ''
    for (let l = 0.1; l < 48; l += 0.064) {
      let x = Math.round(o.x + d.x * l),
        y = o.y + d.y * l,
        z = Math.round(o.z + d.z * l),
        k = key(x, z)
      if (prev !== k) {
        prev = k
        const h = elev(s, x, z),
          crop = s.plots[k],
          m = s.machines[k],
          f = feature(s, x, z)
        this.top = bridge(s, x, z) ? 0 : h < 0 && !s.edits[k] ? -0.26 : h
        this.hit =
          this.top +
          (crop?.id
            ? 0.1 + crop.growth * 0.6
            : m
              ? m.id.endsWith('elt')
                ? 0.24
                : 0.88
              : trees.includes(f)
                ? 2.25
                : f
                  ? 0.55
                  : 0)
        this.place =
          this.home.visible &&
          places.find(
            (p, i) =>
              this.houses[i].visible && Math.abs(p.x - x) < p.w && Math.abs(p.z - z) < p.d && y < [5, 7, 3][i],
          )
      }
      if (y <= this.hit || this.place) return { x, z, k, y: this.top, place: this.place || null }
    }
    return null
  }
  move(dx, dz, dt, jump = false, run = false) {
    const { s, yaw } = this,
      p = s.player,
      cos = Math.cos(yaw),
      sin = Math.sin(yaw),
      dist = Math.max(1, Math.hypot(dx, dz))
    const speed = ((run ? 6.1 : 3.9) * dt) / dist
    const x = (cos * dx + sin * dz) * speed,
      z = (-sin * dx + cos * dz) * speed
    const at = (x, z) => floorAt(s, Math.round(x), Math.round(z))
    const allowed = (x, z) => !solid(s, Math.round(x), Math.round(z)) && at(x, z) <= this.ground + 1.06
    const grounded = this.ground <= at(p.x, p.z) + 0.02
    if (grounded && jump) this.velocity = 6.55
    this.moving = Math.hypot(x, z) > 0.001
    if (this.moving) {
      if (allowed(p.x + x, p.z)) p.x += x
      if (allowed(p.x, p.z + z)) p.z += z
      p.face = Math.atan2(x, z)
      this.walk += dt * (run ? 15 : 10)
    }
    this.velocity -= 18 * dt
    this.ground += this.velocity * dt
    const h = at(p.x, p.z)
    if (this.ground <= h) {
      this.velocity = 0
      this.ground = h
    }
  }
  burst(k, kind) {
    if (!k) return
    this.interact = 0.36
    if (!this.s.settings.motion) return
    const [x, z] = k.split(',').map(Number),
      y = elev(this.s, x, z) + 0.26
    for (let i = 0; i < 10; i++) {
      const a = Math.random() * 6.28
      this.particles.push({
        x,
        y,
        z,
        dx: 1.7 * Math.sin(a),
        dz: 1.7 * Math.cos(a),
        dy: 2.1 + Math.random() * 2.1,
        age: 0,
        col: kind === 'water' ? '#9eefff' : i % 2 ? '#ffef90' : '#fffccd',
      })
    }
  }
  environment(dt) {
    const { s, time: t, bits, scene, sun, ambient } = this,
      p = s.player,
      light = daylight(s),
      rain = weather(s) === 'rain',
      night = 1 - light
    const px = Math.round(p.x),
      pz = Math.round(p.z)
    sun.position.set(px - 16, 15 + light * 10, pz + 10)
    sun.target.position.set(px, 0, pz)
    sun.color.copy(tint('#ffae67')).lerp(tint('#fff1d2'), light)
    sun.intensity = rain ? 0.46 : 0.26 + light * 2.28
    ambient.color.copy(tint('#8298f9')).lerp(tint('#edf6ff'), light)
    ambient.groundColor.copy(tint('#9386d4')).lerp(tint('#fdd2c5'), light)
    ambient.intensity = 0.8 + light * 0.71
    scene.fog.color.copy(tint('#263c6e')).lerp(tint(rain ? '#a7c3da' : '#bceaf2'), light)
    scene.fog.density = (rain ? 0.037 : 0.019) + (s.settings.quality === 'low' ? 0.008 : 0)
    this.sky(this.cam, t, s.hour, weather(s))
    this.glow.position.set(p.x, this.ground + 2.35, p.z + 1)
    this.glow.intensity = night * 7.4
    this.houseLight.intensity = this.home.visible ? night * 12 : 0
    this.canopy.intensity = this.home.visible ? night * 10 : 0
    this.halo.opacity = night * 0.95
    this.spill.opacity = night * 0.52
    let lampCount = 0
    const lamp = (x, y, z, base, r = 2.35) => {
      if (night < 0.035 || lampCount >= this.lights.length || Math.hypot(x - p.x, z - p.z) > 28) return
      const { glow, ground } = this.lights[lampCount++]
      glow.visible = true
      glow.scale.setScalar(r)
      glow.position.set(x, y, z)
      glow.position.addScaledVector(vec.subVectors(this.cam.position, glow.position).normalize(), 0.29)
      ground.visible = base != null
      ground.position.set(x, (base || 0) + 0.062, z)
    }
    if (this.home.visible && night > 0.035) {
      for (const [x, z] of this.lanterns) lamp(x, 1.99, z, 0)
      if (this.houses[1].visible) {
        lamp(4, 3.9, -10.42, null, 2.8)
        for (const sign of [-1, 1]) lamp(4 + sign * 1.28, 1.77, -10.72, null, 2.1)
      }
      if (this.houses[2].visible) for (const sign of [-1, 1]) lamp(-1 + sign * 1.53, 1.89, -8.8, 0, 1.65)
    }
    let count = 0
    const bit = (x, y, z, size, col, h = size, d = size) => {
      if (count >= bits.instanceMatrix.count) return
      matrix.makeScale(size, h, d)
      matrix.setPosition(x, y, z)
      bits.setMatrixAt(count, matrix)
      bits.setColorAt(count++, tint(col))
    }
    if (s.settings.motion) {
      if (this.home.visible)
        for (let i = 0; i < 6; i++) {
          const f = (t * 0.27 + i / 6) % 1
          bit(-8.86 + 1.5 * f, 5.22 + f * 2, -6.7, 0.35 * (1 - f) + 0.09, '#fff5e5')
        }
      for (let i = 0; i < (rain ? 340 : 78); i++) {
        const v = random(i, 5),
          u = random(i, 12)
        const x = px + v * 22 - 11,
          z = pz + u * 21 - 12
        if (rain) bit(x, 8 - ((t * 9 + random(i, 9) * 8) % 8) + this.ground, z, 0.016, '#d3edff', 0.29)
        else {
          const w = Math.sin(1.5 * t + i * 13)
          bit(
            x + Math.sin(t * 0.43 + i),
            this.ground + 1.8 + Math.sin(t * 0.55 + i * 5) * 1.55,
            z + 0.6 * w,
            0.019 + 0.018 * w,
            night > 0.6 ? '#ffea45' : i % 4 ? '#fffab5' : '#fff0df',
          )
        }
      }
    }
    for (const f of this.particles) {
      f.age += dt
      f.x += f.dx * dt
      f.z += f.dz * dt
      f.y += f.dy * dt
      f.dy -= 10 * dt
      if (f.age < 0.64) bit(f.x, f.y, f.z, 0.1 * (1 - f.age / 0.64), f.col)
    }
    this.particles = this.particles.filter((f) => f.age < 0.64)
    bits.count = count
    bits.instanceMatrix.needsUpdate = true
    if (bits.instanceColor) bits.instanceColor.needsUpdate = true
    let n = 0
    for (const m of Object.values(s.machines)) {
      if (n >= 150 || Math.abs(m.x - p.x) > 18 || Math.abs(m.z - p.z) > 18) continue
      const id = Object.keys(m.output).find((k) => m.output[k])
      const y = elev(s, m.x, m.z)
      if ((m.id === 'belt' || m.id === 'fastBelt') && id) {
        const d = m.progress - 0.5
        matrix.makeScale(0.25, 0.21, 0.25)
        matrix.setPosition(m.x + Math.sin(m.dir * 1.57) * d, y + 0.363, m.z + Math.cos(m.dir * 1.57) * d)
        this.cargo.setMatrixAt(n, matrix)
        this.cargo.setColorAt(n++, tint(id === 'iron' ? '#dee8ea' : '#b76b49'))
      } else if (m.id === 'lamp' && m.powered && night > 0.4) {
        lamp(m.x, y + 1.21, m.z, y)
        matrix.makeScale(0.22, 0.28, 0.22)
        matrix.setPosition(m.x, y + 1.21, m.z)
        this.cargo.setMatrixAt(n, matrix)
        this.cargo.setColorAt(n++, tint('#ffff88'))
      }
    }
    for (let i = lampCount; i < this.lights.length; i++)
      this.lights[i].glow.visible = this.lights[i].ground.visible = false
    this.cargo.count = n
    this.cargo.instanceMatrix.needsUpdate = true
    if (n) this.cargo.instanceColor.needsUpdate = true
  }
  frame(dt) {
    this.stream()
    this.camera()
    const { s, hero, parts, gl, cursor } = this,
      p = s.player,
      t = (this.time += dt)
    for (const [k, g] of this.chunks) {
      if (g.userData.dirty) {
        const [a, b] = k.split(',').map(Number)
        this.chunk(a, b, g.userData.high)
      }
      if (g.userData.water) g.userData.water.position.y = 0.022 * Math.sin(t * 1.69)
    }
    if (this.preview) this.preview.visible = false
    if (this.focus) {
      const { x, y, z, k } = this.focus
      cursor.visible = !this.focus.place
      if (
        this.preview &&
        cursor.visible &&
        !s.machines[k] &&
        !s.plots[k] &&
        !s.props[k] &&
        !feature(s, x, z) &&
        !bridge(s, x, z) &&
        !(Math.round(p.x) === x && Math.round(p.z) === z) &&
        y >= 0 &&
        s.inv[this.equipped] > 0
      ) {
        this.preview.visible = true
        this.preview.position.set(x, y + 0.056, z)
        this.preview.rotation.y = (s.dir * Math.PI) / 2
      }
      cursor.position.set(x, y + (s.plots[k]?.id ? 0.09 : s.machines[k] ? 1.04 : 0.036), z)
    } else cursor.visible = false
    hero.position.set(p.x, this.ground + (this.moving ? Math.abs(Math.sin(this.walk)) * 0.087 : 0), p.z)
    hero.rotation.y = p.face
    this.shadow.position.set(p.x, floorAt(s, Math.round(p.x), Math.round(p.z)) + 0.056, p.z)
    parts[0].position.y = s.settings.motion ? Math.sin(2.62 * t) * 0.016 : 0
    this.interact = Math.max(0, this.interact - dt)
    const stride = this.moving ? Math.sin(this.walk) * 0.59 : 0
    const swing = Math.sin(this.interact * 8.72)
    parts[1].rotation.x = stride
    parts[2].rotation.x = -0.33 - stride * 0.36 - swing * 1.17
    this.hand.scale.setScalar(Math.min(0.59, this.cam.aspect * 0.55))
    this.hand.position.set(0.265 * this.cam.aspect - 0.1 * swing, -0.264 + stride * 0.022 + 0.1 * swing, -0.57)
    this.hand.rotation.set(-0.28 - swing * 0.85, -0.38, 0.56 + stride * 0.05)
    this.held.rotation.x = this.equipped === 'can' ? 0.07 : 0.95 - 0.32 * swing
    parts[3].rotation.x = -stride
    parts[4].rotation.x = stride
    this.blades.rotation.z = s.settings.motion ? -t * 0.29 : 0.22
    for (const [i, a] of this.pets.entries()) {
      const w = s.settings.motion ? t * 0.49 + i * 2 : 0
      a.obj.position.set(
        a.x + Math.sin(w) * 0.37,
        0.027 + Math.abs(Math.sin(w * 4)) * 0.046,
        a.z + Math.cos(w) * 0.24,
      )
      a.obj.rotation.y = 1.15 + Math.cos(w) * 2.2
    }
    this.environment(dt)
    if (this.lastShadow === 0 || this.moving || this.interact > 0 || t - this.lastShadow > 0.11) {
      gl.shadowMap.needsUpdate = true
      this.lastShadow = t
    }
    gl.render(this.scene, this.cam)
  }
}

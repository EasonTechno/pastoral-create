import { feature, trees, key, terrain, random, noise, elev, base, path, bridge, inPlace } from './world.js'
import { crop, machine } from './life.js'
import { fence, lamp, sign } from './homestead.js'
import { stage } from './farm.js'

let custom = {}
export function setColors(colors) {
  custom = colors
}
const leaves = {
  oak: ['#488537', '#659e33', '#81b936', '#a2ca3f', '#c1d748'],
  pine: ['#215e50', '#287352', '#388759', '#65a753', '#8db953'],
  gold: ['#c0662d', '#e28d2c', '#f4af31', '#ffca3e', '#ffe076'],
  pink: ['#ba5474', '#e36c86', '#fb889e', '#ffa5ae', '#ffcac1'],
}
function tree(b, id, r, near) {
  const colors =
      custom.foliage && id === 'oak'
        ? leaves[id].map((v, i) => (i === 2 || i === 3 ? custom.foliage : v))
        : leaves[id],
    height = (id === 'pine' ? 4.9 : 3.65) + r * 1.3
  b(0, height * 0.39, 0, 0.48, height * 0.78, 0.48, custom.wood || '#744332')
  if (near) {
    b(0.09, 0.64, 0.23, 0.19, 1.26, 0.068, '#965a35')
    b(-0.15, 0.28, 0.1, 0.53, 0.55, 0.55, '#603f32')
    b(0.15, 0.18, -0.17, 0.55, 0.36, 0.51, '#73452b')
    b(0.39, 1.78, 0, 0.24, 1.34, 0.27, '#70422a', -0.65)
    b(-0.41, 2.13, 0, 0.29, 1.2, 0.27, '#80432c', 0.7)
  }
  if (id === 'pine') {
    for (let i = 0; i < 4; i++) {
      const w = 2.45 - i * 0.51
      b(0, height - 3.08 + i * 0.96, 0, w, 1.15, w, colors[i])
      if (near) b(0.12, height - 2.72 + i * 0.96, 0.07, w * 0.75, 0.86, w * 1.07, colors[i + 1])
    }
    b(0.02, height + 0.54, 0, 0.51, 0.66, 0.51, colors[4])
    return
  }
  const y = height - 1.1
  b(0, y - 0.5, 0, 2.44, 1.04, 2.15, colors[0])
  b(0, y + 0.18, 0, 2.8, 1.14, 2.51, colors[2])
  b(-0.18, y + 1, 0.07, 1.77, 1, 1.89, colors[3])
  if (!near) return
  for (let i = 0; i < 13; i++) {
    const a = (i + r) * 2.4,
      t = i / 13,
      d = 1.05 + 0.46 * Math.sin(a * 33) - Math.max(t - 0.5, 0) * 1.66
    const x = Math.sin(a) * d,
      z = Math.cos(a) * d,
      h = y - 0.62 + t * 2
    b(x, h, z, 1.05, 0.94, 1.05, colors[Math.floor(t * 3.6) + 1])
    b(x - 0.15, h + 0.42, z - 0.09, 0.79, 0.4, 0.79, colors[Math.min(4, Math.floor(t * 3) + 2)])
    if (i < 7) b(x + 0.28, h - 0.48, z + 0.36, 0.22, 0.26, 0.24, colors[i % 3])
  }
}
const grass = ['#81b948', '#8cbf49', '#94c447', '#99c74d', '#a2c951', '#a7cd52']
const soil = ['#a5704a', '#b0794a', '#9f663c', '#9d653f']
const paths = ['#d3a566', '#dfb46e', '#e0b974', '#e4ba79']
export const palette = {
  grass: '#85be46',
  sand: '#edcc8e',
  stone: '#959496',
  glass: '#6ececf',
  plank: '#be7d46',
  brick: '#b96146',
  path: '#d7b171',
}
const rock = { ore: '#db9767', coal: '#444355', copper: '#e88446', stone: '#c5c3b7', crystal: '#73ede4' }
function flowers(b, r, i, x, z) {
  const color = ['#fff2c4', '#fffbf8', '#ffb016', '#fff7db', '#fe7665', '#eb5671', '#a5a4ff'][i]
  const h = 0.2 + r * 0.21
  b(x, h / 2, z, 0.045, h, 0.05, '#548337')
  b(x + 0.058, 0.098, z, 0.13, 0.068, 0.071, '#639a2f', 0.4)
  b(x, h, z, 0.19, 0.095, 0.115, color)
  b(x, h, z, 0.105, 0.09, 0.18, color)
  b(x, h + 0.039, z, 0.077, 0.076, 0.077, '#ffb11d')
}
export function column(batch, s, x, z, near) {
  const k = key(x, z),
    h = elev(s, x, z),
    type = terrain(s, x, z, h),
    f = feature(s, x, z, h),
    p = s.plots[k],
    m = s.machines[k]
  const r = random(x, z, 18),
    t = random(x, z, 38),
    n = random(x, z, 58),
    isWater = h < 0 && base(s, x, z) < 0 && !s.edits[k]
  let color = palette[type] || '#987458'
  if (type === 'grass') {
    const v = noise(x, z, 5, 42) * 0.65 + r * 0.35
    color = (s.planet === 1 ? ['#648a8b', '#6fada3', '#76b19b', '#90b890', '#94c491', '#9ad497'] : grass)[
      Math.floor(v * 6)
    ]
  }
  if (type === 'path') color = paths[Math.floor(r * 4)]
  if (p) color = p.wet ? '#79432f' : soil[Math.floor(r * 4)]
  if (p && custom.soil && !p.wet) color = custom.soil
  else if (!p && custom[type]) color = custom[type]
  if (isWater) color = '#478e94'
  const ground = batch.ground,
    decor = batch.decor
  const b = (a, b, c, ...rest) => decor(x + a, h + b, z + c, ...rest)
  if (near) {
    let bottom = Math.min(h - 0.4, elev(s, x - 1, z), elev(s, x + 1, z), elev(s, x, z - 1), elev(s, x, z + 1))
    if (bottom < h - 0.42) {
      ground(
        x,
        (bottom + h - 0.32) / 2,
        z,
        1,
        h - bottom - 0.32,
        1,
        type === 'grass' ? '#9c6744' : type === 'sand' ? '#c89969' : color,
      )
      if (type === 'grass') b(0.1, -0.37, 0.496, 0.41, 0.21, 0.016, color)
    }
    ground(x, h - 0.18, z, 1, 0.36, 1, color)
  } else ground(x, h - 1.5, z, 1, 3, 1, color)
  if (bridge(s, x, z) && f === 'post') lamp((a, b, c, ...args) => decor(x + a, b, z + c, ...args))
  if (isWater) {
    batch.water(
      x,
      -0.315,
      z,
      1,
      0.08,
      1,
      custom.water || ['#42bcba', '#50c7c0', '#44bfbd', '#45b9bd'][Math.floor(r * 4)],
    )
    if (near && r < 0.21 && !bridge(s, x, z)) {
      batch.water(x + t * 0.58 - 0.29, -0.264, z, 0.28 + t * 0.44, 0.014, 0.049, '#bdf8e4')
      if (n < 0.45) batch.water(x - 0.3, -0.265, z + 0.13, 0.24, 0.013, 0.05, '#81e7d7')
    }
    if (near && t < 0.09 && !bridge(s, x, z)) {
      decor(x, -0.231, z, 0.61, 0.061, 0.5, '#56985a')
      decor(x - 0.13, -0.23, z + 0.2, 0.35, 0.06, 0.32, '#70ac55')
      if (n > 0.32) {
        decor(x, -0.15, z, 0.21, 0.15, 0.25, '#ff9cb4')
        decor(x, -0.06, z, 0.12, 0.11, 0.12, '#ffdb5a')
      }
    }
    return
  }
  if (inPlace(s, x, z) || bridge(s, x, z)) return
  if (f && trees.includes(f)) {
    if (near) batch.tree((b) => tree(b, f, r, true), x, h, z)
    else tree(b, f, r, false)
    return
  }
  if (!near) return
  if (p) {
    for (let i = -1; i <= 1; i++) b(i * 0.3, 0.033, 0, 0.244, 0.072, 0.91, p.wet ? '#64382a' : '#895030')
    if (p.id) crop(b, p.id, stage(p), r)
  } else if (m) {
    const bb = (a, y, c, w, hh, d, col, rz = 0, ry = 0, rx = 0) =>
      batch.orient(x, h, z, m.dir, a, y, c, w, hh, d, col, rz, ry, rx)
    machine(bb, m.id)
  } else if (f === 'rail' || s.props[k] === 'fence') fence(b)
  else if (f === 'post') lamp(b)
  else if (f === 'sign') sign(b)
  else if (rock[f]) {
    b(0.08, 0.28, 0, 0.78, 0.57, 0.64, '#686878')
    b(-0.16, 0.47, 0.04, 0.41, 0.58, 0.53, '#858391')
    b(-0.31, 0.2, 0.23, 0.45, 0.42, 0.43, '#a29c98')
    b(0.29, 0.51, 0.24, 0.2, 0.27, 0.23, rock[f])
    b(-0.17, 0.72, 0.05, 0.32, 0.25 + (f === 'crystal' ? 0.46 : 0), 0.28, rock[f])
    b(-0.05, 0.31, 0.31, 0.17, 0.2, 0.14, rock[f])
    b(0.31, 0.21, -0.26, 0.42, 0.41, 0.4, '#9f9ba0')
  } else if (type === 'grass') {
    if (n < 0.37) {
      const i = Math.floor(t * 7)
      flowers(b, r, i, 0.14 - r * 0.4, t * 0.54 - 0.23)
      if (n < 0.12) flowers(b, t, i, 0.29, -0.24)
    }
    if (r < 0.55) {
      const a = 0.7 * (n - 0.5),
        c = t * 0.8 - 0.4
      b(a, 0.105, c, 0.07, 0.2, 0.069, '#80ac36', 0.17)
      b(a + 0.095, 0.076, c, 0.066, 0.155, 0.078, '#689a38', -0.29)
      b(a - 0.079, 0.066, c - 0.03, 0.073, 0.14, 0.068, '#a6cd3b', 0.46)
    }
    if (t < 0.72) b(t * 0.88 - 0.24, 0.008, 0.34 - r * 0.76, 0.26, 0.016, 0.14, t < 0.28 ? '#b2d455' : '#79b045')
  } else if (type === 'path') {
    b(t * 0.68 - 0.34, 0.012, 0.25 - r * 0.5, 0.16 + n * 0.16, 0.024, 0.12, t < 0.53 ? '#c18f55' : '#f3d08a')
    if (r < 0.39) b(0.15, 0.019, 0.32, 0.107, 0.042, 0.1, '#b0895d')
    if (Math.abs(x) === 1 && z > -2 && z < 5 && n < 0.62)
      b(Math.sign(x) * 0.29, 0.019, 0.23 - t * 0.46, 0.38, 0.038, 0.38, '#a4c24e')
  }
}

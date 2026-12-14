// A column stores only user edits. Untouched terrain is a function of planet, x and z.
export const key = (x, z) => x + ',' + z
export function random(x, z, s = 0) {
  let h = Math.imul(x, 1597334677) ^ Math.imul(z, 3812015801) ^ Math.imul(s, 1103515245)
  h = Math.imul(h ^ (h >>> 16), 0x45d9f3b)
  h = Math.imul(h ^ (h >>> 16), 0x45d9f3b)
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296
}
export const places = [
  { id: 'cottage', name: '农舍', x: -7, z: -6, w: 2.9, d: 2.2 },
  { id: 'mill', name: '风车磨坊', x: 4, z: -12, w: 2.05, d: 1.9 },
  { id: 'market', name: '星港集市', x: -1, z: -10, w: 1.82, d: 1.3 },
]
export const inPlace = (s, x, z) =>
  s.planet === 0 && places.find((p) => Math.abs(p.x - x) < p.w && Math.abs(p.z - z) < p.d)
export const bridge = (s, x, z) => !s.planet && x >= 7 && x <= 12 && z >= -5 && z <= -3
export function noise(x, z, l, seed) {
  const a = Math.floor(x / l),
    b = Math.floor(z / l)
  let u = x / l - a,
    v = z / l - b
  u *= u * (3 - 2 * u)
  v *= v * (3 - 2 * v)
  return (
    (1 - v) * ((1 - u) * random(a, b, seed) + u * random(a + 1, b, seed)) +
    v * ((1 - u) * random(a, b + 1, seed) + u * random(a + 1, b + 1, seed))
  )
}
export function base(s, x, z) {
  const seed = s.planet * 3,
    dist = Math.hypot(x, z)
  if (!seed) {
    let river = 9.5 + Math.sin((z + 4) * 0.18) * 1.7 + Math.sin((z + 4) * 0.47) * 0.55
    if (Math.abs(x - river) < 2.4 + Math.sin(z * 0.61) * 0.55 && Math.abs(z) < 47) return -1
    if (dist < 15.5) return 0
  }
  const m = noise(x, z, 18, seed + 23) * 9 + noise(x, z, 7, seed + 41) * 3 + noise(x, z, 41, seed + 29) * 7 - 8.1
  let t = Math.max(0, Math.min(1, (dist - (seed ? 4 : 15)) / 12))
  return Math.max(-2, Math.round(m * t))
}
export const elev = (s, x, z) => s.edits[key(x, z)]?.h ?? base(s, x, z)
export const floorAt = (s, x, z) =>
  bridge(s, x, z) ? 0 : (s.edits[key(x, z)]?.h ?? Math.max(-0.64, elev(s, x, z)))
export const path = (s, x, z) =>
  !s.planet &&
  ((Math.abs(x) < 1.3 && z >= -9 && z <= 9) ||
    (z <= -2 && z >= -3 && x >= -9 && x <= 6) ||
    (z === -4 && x >= 5 && x <= 14) ||
    (z <= -4 && z >= -10 && x === 5) ||
    (z === -4 && x >= -8 && x <= -6) ||
    (z === 5 && x >= -10 && x <= 4))
export function terrain(s, x, z, h = elev(s, x, z)) {
  if (s.edits[key(x, z)]?.type) return s.edits[key(x, z)].type
  if (h < 0) return 'sand'
  if (path(s, x, z)) return 'path'
  if (s.planet === 2) return h > 4 ? 'stone' : 'sand'
  if (h >= 6) return 'stone'
  return 'grass'
}
export const trees = ['oak', 'pine', 'pink', 'gold']
export const fixed = {
  '-10,-3': 'pink',
  '-11,-9': 'oak',
  '-4,-8': 'oak',
  '-7,2': 'oak',
  '-8,6': 'pink',
  '-9,4': 'pine',
  '6,-6': 'pink',
  '7,5': 'oak',
  '7,8': 'pine',
  '-3,-13': 'pine',
  '0,-15': 'pink',
  '-6,-15': 'gold',
  '-7,-1': 'stone',
  '-6,7': 'ore',
  '5,6': 'copper',
  '-10,0': 'ore',
  '6,-2': 'stone',
  '-5,7': 'coal',
  '1,-3': 'sign',
  '-4,-3': 'post',
  '5,4': 'post',
  '-2,5': 'post',
  '3,-9': 'post',
  '-3,-9': 'post',
  '7,-3': 'post',
  '12,-5': 'post',
}
for (let i = -6; i <= -3; i++) fixed[key(i, 4)] = 'rail'
for (let i = 2; i <= 4; i++) fixed[key(i, 4)] = 'rail'
export function feature(s, x, z, h = elev(s, x, z)) {
  let k = key(x, z)
  if (s.edits[k] || s.plots[k] || s.machines[k] || s.props[k]) return null
  if (!s.planet && fixed[k]) return fixed[k]
  if (
    h < 0 ||
    (!s.planet && Math.abs(x) <= 10 && z >= -14 && z <= 9) ||
    bridge(s, x, z) ||
    path(s, x, z) ||
    Math.hypot(x, z) < 4
  )
    return null
  let a = random(x, z, s.planet + 62)
  if (a < 0.065) {
    let t = random(x, z, 31 + s.planet)
    return t < 0.1 + s.planet * 0.14
      ? 'crystal'
      : t < 0.38
        ? 'ore'
        : t < 0.56
          ? 'copper'
          : t < 0.75
            ? 'coal'
            : 'stone'
  }
  if (a > 0.88 && s.planet !== 2 && h < 6) {
    // Keep crowns spaced even when a forest spans two streaming chunks.
    for (let i = -1; i <= 1; i++)
      for (let j = -1; j <= 1; j++) if (random(x + i, z + j, s.planet + 62) > a) return null
    const t = noise(x, z, 7, s.planet + 9) + random(x, z) * 0.2
    return s.planet === 1
      ? t < 0.67
        ? 'pink'
        : 'pine'
      : t < 0.32
        ? 'pink'
        : t < 0.58
          ? 'oak'
          : t < 0.7
            ? 'gold'
            : 'pine'
  }
  return null
}
export const mineral = (s, x, z, h = elev(s, x, z)) => {
  if (h >= 0 && h >= base(s, x, z)) return terrain(s, x, z, h) === 'path' ? 'sand' : terrain(s, x, z, h)
  const t = random(x, z, h * 7 + s.planet)
  return t < 0.055 ? 'crystal' : t < 0.25 ? 'ore' : t < 0.42 ? 'copper' : t < 0.57 ? 'coal' : 'stone'
}
export function solid(s, x, z) {
  if (inPlace(s, x, z)) return true
  const m = s.machines[key(x, z)]
  return !!(
    (m && !['cable', 'belt', 'fastBelt'].includes(m.id)) ||
    trees.includes(feature(s, x, z)) ||
    s.props[key(x, z)] === 'fence'
  )
}
export const regions = ['星穗谷', '绯樱星', '赤砂星']

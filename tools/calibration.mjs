// Materiales planos de estudio. La proyección se aplica una sola vez, en Godot.
import { mkdirSync } from 'node:fs'
import { canvas, box, line, dot, oval, shade, rand, pick, save } from './pixels.mjs'

mkdirSync('art/calibration', { recursive: true })
const ink = 0x211a1b, oak = 0x654332, bronze = 0xa57b48
function panel(x, y, w, h, fill) {
  box(x, y, w, h, ink)
  box(x + 1, y + 1, w - 2, h - 2, 0x98704c)
  box(x + 2, y + 2, w - 4, h - 4, 0x44291d)
  box(x + 3, y + 4, w - 6, h - 7, fill)
}
function wear(w, h, n) {
  for (let i = 0; i < n; i++) {
    const x = rand(w), y = rand(h), c = pick([ink, ink, 0xc3a475])
    for (let j = 0; j < 8; j++) dot(x + rand(5), y + rand(3), c, rand(0.52))
  }
}

canvas(360, 360)
for (let y = 0; y < 360; y += 8) {
  for (let x = -Math.floor(rand(90)); x < 360; x += 90) {
    const wood = shade(0x83573e, rand(24) - 12)
    box(x, y, 90, 8, 0x321f19)
    for (let i = 1; i < 90; i++) {
      for (let j = 1; j < 8; j++) {
        const grain = Math.sin(j * 3.4 + Math.sin(i / 11) + y) * 6
        dot(x + i, y + j, shade(wood, grain + (j === 1 ? 12 : 0) - (i < 3 ? 9 : 0)))
      }
    }
    for (const j of [2, 6]) dot(x + 3, y + j, ink)
    for (let k = 0; k < 4; k++) {
      const px = x + rand(67), py = y + rand(8)
      line(px, py, px + rand(21), py, pick([0xd4b485, ink]), rand(0.32))
    }
  }
}
wear(360, 360, 820)
save('calibration/boards', 27)

canvas(288, 104)
for (let x = 0; x < 288; x++) {
  const damp = 15 + Math.sin(x / 8) * 9 + Math.cos(x / 3) * 4 + rand(6)
  for (let y = 0; y < 104; y++) {
    const a = Math.abs(x % 12 - 6), b = Math.abs((y + (x % 24 < 12 ? 9 : 0)) % 18 - 9)
    const vine = a === 0 || a + b === 6 || (a < 3 && b < 3)
    const stain = y < damp ? rand(35) + 10 : 0
    dot(x, y, shade(0xada083, (vine ? -25 : 0) - stain + Math.cos(x / 5) * 5))
  }
}
for (let i = 0; i < 35; i++) {
  let x = rand(288), y = rand(60)
  for (let j = 0; j < 15; j++) {
    x += rand(3) - 1.5
    dot(x, y++, ink, rand(0.62))
    if (i % 3 === 0) line(x + 1, y, x + rand(6), y, 0x594e43, rand(0.6))
  }
}
box(0, 70, 288, 34, oak)
for (let x = 0; x < 288; x += 16) panel(x, 74, 16, 25, 0x5e3d2c)
for (const y of [0, 66, 98]) {
  for (let i = 0; i < 6; i++) line(0, y + i, 287, y + i, [ink, bronze, oak, 0x44291d, bronze, ink][i])
}
// Humedad y desgarros junto al friso.
for (const [cx, cy, r] of [[11, 6, 11], [262, 40, 10], [159, 9, 8], [67, 58, 12], [277, 6, 13]]) {
  for (let dx = -r; dx <= r; dx++) {
    const depth = Math.sqrt(r*r - dx*dx) * (0.6 + rand(0.65))
    for (let dy = -depth; dy < depth; dy++) {
      const y = Math.round(cy + dy)
      if (y <= 5 || y >= 66) continue
      const t = Math.abs(dy) / depth
      dot(cx + dx, y, t > 0.72 ? 0x4c382a : 0x645747, 0.5 + rand(0.45))
      if (t > 0.84 && dy > 0) dot(cx + dx, y + 1, 0xd7b37f, 0.75)
    }
  }
}
wear(288, 104, 440)
save('calibration/paper', 25)

canvas(174, 164)
for (let i = 0; i < 174; i++) for (let j = 0; j < 164; j++) {
  const x = Math.abs(i - 86.5), y = Math.abs(j - 81.5), edge = Math.min(87 - x, 82 - y)
  const d = Math.abs(x % 14 - 7) + Math.abs(y % 14 - 7)
  const medallion = x + y + Math.sin(Math.atan2(y, x) * 8) * 3
  let c = d < 3 ? 0x9c533e : d < 5 ? 0x562b26 : 0x813634
  if (medallion < 46) c = medallion % 9 < 2 ? bronze : d < 5 ? 0x863b33 : 0x43302c
  if (edge < 16) c = [1, 4, 13, 15].includes(Math.floor(edge)) || d < 3 ? 0xb48c56 : d < 6 ? 0x60302a : 0x342c28
  dot(i, j, shade(c, Math.sin(x / 11 + y / 9) * 8))
}
wear(174, 164, 660)
save('calibration/weave', 35)

canvas(40, 80)
for (let x = 0; x < 40; x++) line(x, 0, x, 79, shade(oak, rand(20) - 5))
for (const x of [3, 21]) for (const [y, h] of [[4, 39], [46, 30]]) panel(x, y, 16, h, 0x79513b)
box(2, 37, 4, 10, bronze)
oval(4, 41, 2, 2, 0xdbad68)
wear(40, 80, 52)
save('calibration/leaf', 19)

canvas(78, 52)
panel(0, 0, 78, 52, ink)
for (let x = 4; x < 74; x++) {
  for (let y = 4; y < 48; y++) {
    const glass = shade(0x77929c, Math.sin(x / 3) * 6 - y * 0.75)
    dot(x, y, (x + y) % 16 === 0 || (x - y) % 16 === 0 ? 0x354148 : glass)
  }
  if (rand() < 0.32) line(x, 4, x, 4 + rand(35), 0x171f20, rand(0.35))
}
for (const x of [26, 50]) box(x, 3, 3, 46, ink)
box(3, 24, 72, 3, ink)
save('calibration/glass', 20)

canvas(19, 28)
oval(9, 17, 4, 9, ink)
oval(9, 17, 3, 8, bronze)
for (const side of [-1, 1]) {
  const x = 9 + side * 6
  line(9, 19, x, 14, bronze)
  line(9, 20, x, 15, ink)
  box(x - 2, 13, 5, 2, bronze)
  box(x - 1, 6, 3, 7, 0xe7be82)
  oval(x, 3, 1, 2, 0xffc951)
  line(x, 3, x, 5, 0xfff9cd)
}
save('calibration/sconce', 9)

// Veta para caras de mobiliario y una pequeña marina enmarcada.
canvas(96, 96)
for (let x = 0; x < 96; x++) for (let y = 0; y < 96; y++) {
  const grain = Math.sin(x * 3.35 + Math.sin(y / 16 + x / 7)) * 14 + rand(21)
  dot(x, y, shade(0xc1ab94, grain))
}
wear(96, 96, 80)
save('calibration/grain', 12)

canvas(48, 42)
panel(0, 0, 48, 42, bronze)
panel(4, 4, 40, 34, 0x818076)
for (let x = 7; x < 41; x++) {
  const y = 20 + Math.sin(x / 8) * 2 + rand(3)
  line(x, y, x, 34, 0x46484a)
  line(x, y, x, 24, 0x313638)
}
oval(30, 13, 3, 3, 0xd5b781)
for (let i = 0; i < 30; i++) {
  const y = 26 + rand(8), x = 8 + rand(29)
  line(x, y, x + 3, y, 0xcbb592, rand(0.33))
}
for (const x of [10, 14, 37]) {
  const h = Math.floor(rand(9) + 7)
  line(x, 24, x, 24 - h, ink)
  for (let k = 1; k < h; k++) line(x - k / 5, 24 - h + k, x + k / 5, 24 - h + k, ink, 0.8)
}
save('calibration/coast', 26)

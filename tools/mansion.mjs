import { mkdirSync } from 'node:fs'
import { canvas, box, dot, line, rand, shade, save } from './pixels.mjs'

mkdirSync('art/mansion', { recursive: true })
// Losa húmeda. Cuatro hiladas y juntas con un borde gastado.
canvas(128, 128)
box(0, 0, 128, 128, 0x332e2a)
for (let y = 0; y < 128; y += 32) {
  for (let x = 0; x < 128; x += 32) {
    const stone = (x + y) % 64 === 0 ? 0x8d846f : 0x615f5b
    for (let v = 1; v < 31; v++) for (let u = 1; u < 31; u++) {
      const vein = Math.sin((u + v) * 0.34 + Math.sin(u * 0.17 + x) * 1.8)
      const edge = u === 1 || v === 1 ? 12 : u === 30 || v === 30 ? -17 : 0
      dot(x + u, y + v, shade(stone, rand(21) - 13 + vein * 9 + edge))
    }
    const crack = x + 7 + rand(12)
    line(crack, y + 24, crack + 7, y + 29, 0x433e37, 0.65)
  }
}
save('mansion/stone', 28)

// Umbral alto. La luz del tramo alcanza el marco y se extingue en el hueco.
canvas(68, 61)
for (let y = 0; y < 61; y++) for (let x = 0; x < 68; x++) {
  const edge = Math.min(x, 67 - x, y)
  const trim = [0x2d1f19, 0x8e674a, 0x64452e, 0x503829, 0x35251f, 0x5c4331]
  const recess = y < 52 ? 0x171719 : 0x332b23
  dot(x, y, shade(trim[edge] ?? recess, rand(9) - 5 + (y > 56 ? 5 : 0)))
}
line(6, 51, 61, 51, 0x4a3c2d)
line(3, 60, 64, 60, 0x8c694d)
save('mansion/stair-opening', 19)

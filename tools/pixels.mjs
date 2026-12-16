// Offline pixel drawing helpers. Only uses Node's standard library.
import { deflateSync, crc32 } from 'node:zlib'
import { mkdirSync, writeFileSync } from 'node:fs'

mkdirSync('art', { recursive: true })
let seed = 7463
export const rand = (max = 1) => {
  seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0
  return seed / 4294967296 * max
}
export const pick = a => a[Math.floor(rand(a.length))]
let w, h, ox, oy, pixels
export function canvas(width, height, x = 0, y = 0) {
  w = width
  h = height
  ox = x
  oy = y
  pixels = Buffer.alloc(w * h * 4)
}

const clamp = v => Math.max(0, Math.min(255, v | 0))
export function shade(c, n) {
  return (clamp((c >> 16) + n) << 16) | (clamp((c >> 8 & 255) + n) << 8) | clamp((c & 255) + n)
}

// Project a vertical face along one of the two 2:1 wall axes.
let slope = 0, pivot = 0
export function face(origin, side, draw) {
  slope = side / 2
  pivot = origin
  draw()
  slope = 0
}

export function dot(x, y, color, alpha = 1) {
  y += Math.floor((Math.round(x) - pivot) * slope)
  x = Math.round(x) + ox
  y = Math.round(y) + oy
  if (x < 0 || y < 0 || x >= w || y >= h) return
  const i = (w * y + x) * 4
  const a = pixels[i + 3] / 255 * (1 - alpha)
  for (let k = 0; k < 3; k++) {
    const target = color >> (16 - k * 8) & 255
    pixels[i + k] = (target * alpha + pixels[i + k] * a) / (alpha + a)
  }
  pixels[i + 3] = 255 * (alpha + a)
}

export function line(x, y, u, v, color, a = 1) {
  const count = Math.ceil(Math.max(Math.abs(x - u), Math.abs(y - v), 1))
  for (let j = 0; j <= count; j++) dot(x + (u - x) * j / count, y + (v - y) * j / count, color, a)
}

export function box(x, y, width, height, color, a = 1) {
  for (let j = 0; j < height; j++) line(x, y + j, x + width - 1, y + j, color, a)
}

export function oval(x, y, rx, ry, c, a = 1) {
  for (let j = -ry; j <= ry; j++) {
    const dx = Math.round(rx * Math.sqrt(1 - (j / ry) ** 2))
    line(x - dx, y + j, x + dx, y + j, c, a)
  }
}

export function poly(coords, c, a = 1) {
  const ys = coords.filter((_, i) => i % 2)
  for (let y = Math.min(...ys); y <= Math.max(...ys); y++) {
    const cuts = []
    for (let i = 0; i < coords.length; i += 2) {
      const [x1, y1] = coords.slice(i, i + 2)
      const k = (i + 2) % coords.length
      const x2 = coords[k], y2 = coords[k + 1]
      if ((y1 > y) !== (y2 > y)) cuts.push(x1 + (x2 - x1) * (y - y1) / (y2 - y1))
    }
    cuts.sort((u, v) => u - v)
    for (let i = 1; i < cuts.length; i += 2) line(cuts[i - 1], y, cuts[i], y, c, a)
  }
}

function int(value) {
  const buf = Buffer.alloc(4)
  buf.writeUInt32BE(value)
  return buf
}
function chunk(type, data) {
  const body = Buffer.concat([Buffer.from(type), data])
  return Buffer.concat([int(data.length), body, int(crc32(body))])
}

export function save(name, grain = 12) {
  const rows = []
  for (let y = 0; y < h; y++) {
    const row = pixels.subarray(w * y * 4, w * (y + 1) * 4)
    for (let i = 0; i < row.length; i += 4) {
      if (!row[i + 3]) continue
      const n = (rand() + rand() - 1) * grain
      for (let j = 0; j < 3; j++) row[i + j] = clamp(row[i + j] + n)
    }
    rows.push(Buffer.from([0]), row)
  }
  writeFileSync('art/' + name + '.png', Buffer.concat([
    Buffer.from('89504e470d0a1a0a', 'hex'),
    chunk('IHDR', Buffer.concat([int(w), int(h), Buffer.from([8, 6, 0, 0, 0])])),
    chunk('IDAT', deflateSync(Buffer.concat(rows))),
    chunk('IEND', Buffer.alloc(0))
  ]))
}

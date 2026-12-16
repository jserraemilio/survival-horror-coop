// Run from the repository root with node tools/draw.mjs.
import { canvas, rand, pick, shade, dot, line, box, poly, oval, save, face } from './pixels.mjs'

const ink = 0x171418, brass = 0xbb8850, gold = 0xe7bd7a
const oak = 0x553429, edge = 0x956343, dark = 0x321f1d
const colors = [0x6e3327, 0x5a614a, 0x93492b, 0x433434, 0x856445, 0x364947]

function panel(x, y, w, h, color = oak, rim = edge) {
  box(x, y, w, h, ink)
  box(x + 1, y + 1, w - 2, h - 2, rim)
  box(x + 2, y + 2, w - 3, h - 3, color)
  line(x + 2, y + h - 2, x + w - 2, y + h - 2, shade(color, -15))
}
function floor() {
  // 2:1 floorboards in projected coordinates.
  const boards = new Map()
  for (let y = -160; y <= 170; y++) {
    for (let x = -408 + Math.abs(y) * 2; x <= 408 - Math.abs(y) * 2; x++) {
      const u = x + 2 * y + 500, v = 2 * y - x + 500
      const row = Math.floor(u / 16), col = (v + row * 53) % 119
      const key = row * 100 + Math.floor((v + row * 53) / 119)
      if (!boards.has(key)) boards.set(key, rand(21) - 11)
      const n = boards.get(key) + Math.sin(u * 3 + v / 27) * 4
      const fade = Math.max(0, Math.max(Math.abs(x) + 2 * Math.abs(y) - 345, -y * 2 - 260)) * .45
      const seam = !col || !(u % 16)
      dot(x, y, shade(0x825640, n - fade + (seam ? -37 : u % 16 === 1 ? 16 : 0)))
    }
  }
  for (let i = 0; i < 3100; i++) {
    const y = rand(315) - 153, x = (rand(2) - 1) * (396 - Math.abs(y) * 2)
    const s = rand(10)
    line(x, y, x + s, y + s / 2, pick([ink, ink, gold]), rand(.32))
  }
  // Worn wool runner, repeated florets and stepped medallions.
  for (let y = -130; y < 129; y++) {
    for (let x = -87; x <= 87; x++) {
      const d = Math.min(87 - Math.abs(x), (129 - Math.abs(y)) * 1.65)
      let c = 0x752e29
      const nx = Math.abs(x), ny = Math.abs(y * 1.65)
      const motif = Math.abs(nx % 18 - 9) + Math.abs(ny % 18 - 9)
      const m = nx + Math.abs((ny + 69) % 138 - 69)
      if (motif < 3 || Math.floor(motif) === 7) c = 0x90412d
      if (m < 57) c = m % 17 < 3 ? 0xb1814a : m % 17 < 6 ? 0x491e22 : 0x443933
      if (m < 10 || m < 42 && motif < 3) c = 0xce965b
      if (d < 21) c = [1, 4, 17, 20].includes(Math.floor(d)) ? brass : d < 5 || d > 16 ? dark : motif < 5 ? 0xac7141 : 0x42342d
      dot(x, y, shade(c, rand(24) - 12 + Math.sin(x / 8 + y / 12) * 6), .9)
    }
    for (const x of [-88, 88]) line(x, y, x + Math.sign(x) * rand(4), y, 0xa7845a, .7)
  }
  // Scuff marks, plaster chips and a broken trail to the door.
  for (let i = 0; i < 2100; i++) {
    const y = rand(304) - 150, x = pick([-1, 1]) * (400 - Math.abs(y) * 2 - rand() ** 2 * 105)
    oval(x, y, Math.floor(rand(4)), Math.floor(rand(2)), pick([ink, gold, dark]), rand(.65))
  }
  for (const [x, y] of [[-257,-12],[-244,-6],[-232,-18],[-213,29],[-205,43],[85,-83],[93,-74],[276,9],[45,141]]) {
    const tilt = rand(10) - 5
    for (let j = 0; j < 11; j++) {
      const u = x + j * tilt / 6
      line(u, y + j + 1, u + 16, y + j - tilt + 1, dark)
      line(u, y + j, u + 16, y + j - tilt, j === 10 ? edge : 0xb69c75)
      if (j % 2 && j < 8) line(u + 3, y + j, u + 10, y + j - tilt * .55, oak, .7)
    }
  }
  for (let i = 0; i < 520; i++) {
    const y = rand(205) - 155, x = 52 * Math.sin(y / 60) + 49
    const radius = 4 + 16 * Math.sin((y - 10) / 19) ** 6
    oval(x + (rand(2) - 1) * radius, y, Math.floor(rand(radius * .56)), Math.floor(rand(4)), 0x310809, .43 + rand(.48))
    dot(x + rand(60) - 30, y, 0x520b0a)
    if (i % 6 === 0) line(x, y, x + rand(18), y - rand(8), 0x711912, .48)
  }
}

function candle(x, y) {
  box(x - 3, y, 7, 2, brass)
  box(x - 1, y - 10, 3, 10, 0xffd18a)
  oval(x, y - 12, 1, 3, 0xffac4e)
  line(x, y - 11, x, y - 14, 0xffffce)
}
function sconce(x, y) {
  oval(x, y + 2, 5, 10, dark)
  oval(x, y, 3, 7, brass)
  for (const s of [-1, 1]) {
    line(x, y + 4, x + 8 * s, y, brass)
    line(x, y + 5, x + 8 * s, y + 1, ink)
    candle(x + 8 * s, y)
  }
  line(x, y, x, y + 12, gold)
}

function walls() {
  for (let x = -408; x <= 408; x++) {
    if (Math.abs(x) < 33) continue
    const y = Math.floor(Math.max(-160, Math.abs(x) / 2 - 204))
    const strip = (Math.abs(x) - 88 + 96) % 24
    const stain = rand(20) + 15 * Math.sin(x / 15)
    for (let h = 0; h <= 119; h++) {
      const mold = h > 103 - stain * rand() ? rand(54) : 0
      const print = (Math.abs(strip - 12) + Math.abs(h % 22 - 11)) % 11 < 2
      let c = shade(0x908168, (print ? -16 : 0) - mold - stain * .55 + rand(10))
      if (h < 39) c = shade(oak, strip < 4 ? -20 : strip < 6 ? 21 : -4)
      if (h < 7 || h > 34 && h < 42 || h > 106) c = [3, 7, 10].includes(h % 12) ? edge : h % 4 === 0 ? ink : dark
      if (strip === 0) c = shade(c, -14)
      dot(x, y - h, c)
    }
    if (rand() < .29) line(x, y - 105, x, y - 105 + rand(52), ink, rand(.42))
  }
  for (const s of [-1, 1]) {
    for (const x of [88, 219, 333, 403]) {
      const y = Math.floor(x / 2 - 204)
      panel(s * x - 6, y - 120, 13, 122, dark)
      panel(s * x - 4, y - 113, 9, 100)
      for (const h of [2, 12, 108, 115]) panel(s * x - 8, y - h - 5, 17, 7)
    }
    sconce(s * 62, -225)
    sconce(s * 330, -108)
    // Low cutaway rim on the near walls.
    for (let i = 68; i <= 408; i++) {
      const y = Math.floor(204 - i / 2)
      line(i * s, y - 5, i * s, y + 12, ink)
      line(i * s, y - 5, i * s, y - 2, i % 30 ? oak : dark)
      dot(i * s, y - 5, edge)
    }
  }
  box(-68, 166, 137, 16, ink)
  box(-68, 165, 137, 4, oak)
  line(-68, 165, 68, 165, edge)
  // Recessed passage and door casing.
  for (let y = -254; y < -159; y++) {
    for (let x = -33; x <= 33; x++) {
      const tile = (Math.floor((x + 2 * y) / 18) + Math.floor((2 * y - x) / 18)) & 1
      dot(x, y, shade(tile ? 0x625e55 : 0x333333, (y + 160) * .49))
    }
  }
  for (const x of [-38, 38]) {
    panel(x - 6, -258, 13, 100, dark)
    panel(x - 4, -253, 9, 85)
    panel(x - 7, -172, 15, 15)
  }
  panel(-46, -266, 93, 12)
  panel(-49, -269, 99, 6)
  oval(0, -263, 8, 6, dark)
  oval(0, -263, 4, 4, brass)
  box(-32, -162, 65, 3, edge)
}

function portrait(x, y) {
  panel(x - 24, y - 30, 49, 61, oak, gold)
  panel(x - 21, y - 27, 43, 55, 0x2d2623, brass)
  oval(x, y - 7, 11, 15, ink)
  oval(x + 1, y - 5, 7, 10, 0x91684a)
  oval(x - 2, y - 11, 8, 5, dark)
  oval(x - 2, y - 6, 2, 1, ink)
  oval(x + 5, y - 6, 2, 1, ink)
  line(x + 2, y - 5, x + 2, y - 1, brass)
  poly([x - 19, y + 26, x - 15, y + 10, x, y + 4, x + 16, y + 10, x + 20, y + 26], ink)
  poly([x - 6, y + 4, x, y + 18, x + 5, y + 4], 0x95836a)
  for (const s of [-1, 1]) for (const k of [-1, 1]) oval(x + s * 21, y + k * 27, 3, 3, brass)
}
function windowPane(x, y) {
  oval(x, y, 25, 30, dark)
  oval(x, y, 20, 25, 0x668394)
  box(x - 20, y, 41, 46, 0x567586)
  for (let i = -20; i <= 20; i++) {
    for (let j = -24; j < 46; j++) {
      if (j < 0 && (i / 20) ** 2 + (j / 25) ** 2 > 1) continue
      if ((2 * i + j) % 18 === 0 || (2 * i - j) % 18 === 0) dot(x + i, y + j, dark)
      if (rand() < .08) line(x + i, y + j, x + i, y + j + rand(6), 0xabc6bf, .3)
    }
  }
  for (const d of [-22, 0, 22]) panel(x + d - 2, y - (d ? 5 : 26), 5, d ? 52 : 73, dark)
  for (const d of [0, 23, 45]) panel(x - 25, y + d, 51, 5)
}

canvas(960, 680, 480, 360)
floor()
walls()
face(-170, -1, () => portrait(-170, -193))
face(176, 1, () => windowPane(176, -195))
save('hall', 24)

function prop() { canvas(160, 160, 80, 132) }

prop()
for (let x = -32; x <= 32; x++) {
  line(x, -94, x, 0, shade(0x794731, x % 9 === 0 ? -23 : rand(15)))
}
for (const x of [-27, 2]) for (const [y, h] of [[-89, 46], [-39, 33]]) {
  panel(x, y, 26, h, dark)
  panel(x + 3, y + 3, 20, h - 6, 0x693e2a)
}
panel(-31, -49, 7, 14, brass, gold)
oval(-27, -44, 3, 3, brass)
dot(-28, -45, gold)
save('door')

prop()
poly([-50,-71, 27,-110, 50,-99, -27,-60], edge)
poly([-50,-71, -27,-60, -27,24, -50,12], dark)
for (let x = -28; x <= 50; x++) {
  const y = Math.floor(11 - x / 2)
  line(x, y - 85, x, y, ink)
}
for (const level of [8, 28, 48, 68]) {
  for (let x = -25; x < 42;) {
    const w = Math.ceil(rand(4)) + 2, h = 11 + rand(7), c = pick(colors)
    for (let j = 0; j < w; j++) {
      const y = Math.floor(11 - (x + j) / 2) - level
      line(x + j, y, x + j, y - h, j === 0 ? ink : j === 1 ? shade(c, 35) : c)
      if (j) dot(x + j, y - h + 3, brass)
    }
    x += w
  }
}
for (const h of [3, 8, 28, 48, 68, 87]) {
  for (let j = 0; j < 5; j++) line(-29, 26 - h + j, 51, -14 - h + j, [edge, oak, oak, dark, ink][j])
}
for (const x of [-28, 11, 47]) panel(x - 2, 10 - Math.floor(x / 2) - 85, 6, 86)
save('library')

prop()
// The clock's right side recedes towards the wall.
poly([18,-86, 32,-93, 32,10, 18,17], dark)
face(18, -1, () => {
  panel(18, -84, 15, 101, dark)
  panel(20, -54, 11, 62, 0x412921)
  for (const y of [-86, -61, 2, 11]) panel(18, y, 17, 7, dark)
})
for (let d = 14; d > 0; d--) oval(d, -93 - d / 2, 17, 15, dark)
face(0, 1, () => {
  panel(-18, -95, 37, 100, dark)
  panel(-14, -67, 29, 64, oak)
  panel(-10, -63, 21, 54, ink)
  line(0, -63, 0, -27, brass)
  oval(0, -25, 6, 7, brass)
  oval(-2, -27, 2, 3, gold)
  for (const y of [-96, -71, -8, 1]) panel(-20, y, 41, 7)
  oval(0, -93, 17, 15, dark)
  oval(0, -86, 15, 15, brass)
  oval(0, -86, 13, 13, 0xd1b183)
  for (let i = 0; i < 12; i++) dot(Math.sin(i * Math.PI / 6) * 11, -86 + Math.cos(i * Math.PI / 6) * 11, ink)
  line(0, -86, 7, -93, ink)
  line(0, -86, -6, -89, ink)
})
save('clock')

prop()
// Wing chair facing the room. Keep the legs vertical and turn the two arms.
for (const [x, y] of [[-33,0], [3,18], [34,2]]) panel(x - 3, y - 18, 6, 20, dark)
face(-36, -1, () => {
  panel(-36, -60, 35, 57, 0x672c28)
  for (let j = 0; j < 11; j++) oval(-19, -60 + j, 17, 7, j < 2 ? edge : 0x77372e)
  for (let x = -31; x < -5; x += 8) for (let y = -53; y < -22; y += 10) {
    oval(x, y, 2, 2, 0x401e20)
    dot(x, y + 2, edge)
  }
})
function arm(x, y) {
  face(x, 1, () => {
    panel(x, y - 34, 39, 26, 0x5b2824)
    for (let j = 0; j < 9; j++) line(x, y - 36 + j, x + 38, y - 36 + j, j < 2 ? 0x9b5137 : 0x73352a)
  })
  panel(x + 33, y - 13, 10, 25, dark)
  oval(x + 38, y - 13, 6, 6, 0x532622)
  oval(x + 38, y - 13, 3, 3, edge)
}
arm(-3, -16)
face(3, -1, () => panel(3, -3, 33, 17, 0x592822))
poly([-31,-20, -2,-35, 34,-17, 4,-2], 0x904635)
line(4, -2, 33, -17, 0xb5704e)
arm(-35, 0)
save('chair', 20)

prop()
for (const x of [-31, -14, 14, 31]) {
  const y = Math.abs(x) === 31 ? 7 : 20
  panel(x - 3, -33, 7, 33 + y)
  oval(x, y, 4, 2, dark)
}
for (let j = 0; j < 9; j++) oval(0, -26 - j, 45, 22, [ink, dark, edge, oak, oak, dark, oak, brass, 0x945f3c][j])
for (let j = 0; j < 18; j++) {
  const x = rand(46) - 23
  line(x, -43 + j, x + 12, -43 + j, dark, .3)
}
for (let j = 0; j < 3; j++) {
  panel(-32 + j * 2, -36 - j * 4, 21, 6, colors[j])
  line(-28 + j * 2, -33 - j * 4, -15 + j * 2, -33 - j * 4, gold)
}
oval(6, -36, 10, 4, dark)
oval(6, -44, 8, 10, 0x3f5150)
oval(3, -46, 3, 6, 0x8c9990)
oval(6, -54, 6, 2, brass)
for (let i = 0; i < 30; i++) {
  const x = rand(41) - 14, y = rand(19) - 79
  line(6, -54, x, y, pick([0x454728, 0x686b39]))
  oval(x, y, 3, 3, pick([0x622627, 0x742628, 0x984031, 0x596035]))
  dot(x - 1, y - 1, edge)
}
candle(26, -32)
save('table')

prop()
poly([-48,-33, -31,-25, -31,23, -48,14], dark)
face(-31, 1, () => panel(-48, -32, 18, 47, dark))
face(0, -1, () => {
  for (const x of [-27, 22]) panel(x, -29, 6, 38)
  panel(-31, -35, 63, 37)
  for (let j = 0; j < 3; j++) {
    panel(-28, -32 + j * 10, 57, 10)
    for (const x of [-15, 15]) oval(x, -27 + j * 10, 2, 1, brass)
  }
  panel(-34, -42, 69, 10)
  box(-32, -42, 65, 6, 0x855739)
})
poly([-50,-34, 17,-68, 34,-59, -33,-25], 0x865337)
line(-33,-25, 34,-59, edge)
line(-50,-34, -33,-25, edge)
oval(12, -55, 10, 3, dark)
oval(12, -61, 5, 6, brass)
box(10, -79, 4, 18, brass)
oval(12, -75, 15, 4, brass)
poly([-3,-75, 4,-97, 20,-97, 27,-75], 0xf6c77e)
for (let i = -2; i <= 2; i++) line(12 + i * 4, -97, 12 + i * 7, -75, 0x986039)
oval(12, -97, 8, 2, 0xffe6a8)
for (let j = 0; j < 4; j++) poly([-34,-38-j,-18,-46-j,-10,-42-j,-26,-34-j], j % 2 ? 0xd2bd98 : edge)
save('lamp')

// Front, profile, back. Reflect the profile and cycle the four gait frames in Godot.
canvas(256, 240)
for (let row = 0; row < 3; row++) {
  for (let frame = 0; frame < 4; frame++) {
    const x = frame * 64 + 32, y = row * 80 + 76
    const bob = frame % 2, step = [0, 1, 0, -1][frame]
    const profile = row === 1, back = row === 2
    const jacket = 0x796c4d, trousers = 0x414442, skin = 0xc98e69
    function limb(x1, y1, x2, y2, r, c) {
      for (let i = 0; i <= 12; i++) {
        const u = x + x1 + (x2 - x1) * i / 12
        const v = y + y1 + (y2 - y1) * i / 12
        oval(u, v, r, r, ink)
      }
      for (let i = 0; i <= 12; i++) {
        const u = x + x1 + (x2 - x1) * i / 12
        const v = y + y1 + (y2 - y1) * i / 12
        oval(u, v, r - 1, r - 1, c)
        dot(u + r - 2, v, shade(c, 32))
      }
    }
    for (const s of [1, -1]) {
      const fx = profile ? s * (2 + 8 * step) : s * 5
      const fy = s * step * (profile ? 2 : 4)
      const knee = profile ? fx * .55 + 3 : s * 4
      const c = profile && s === 1 ? 0x333333 : trousers
      limb(s * 3, -30 + bob, knee, -17 + fy, 5, c)
      limb(knee, -17 + fy, fx, -5 + fy, 4, c)
      oval(x + fx + (profile ? 2 : 0), y - 2 + fy, profile ? 6 : 4, 3, ink)
      line(x + fx - 1, y - 4 + fy, x + fx + 3, y - 4 + fy, 0x70503a)
      line(x + knee - 2, y - 16 + fy, x + knee + 2, y - 17 + fy, dark)
    }
    const b = y + bob
    limb(0, -47 + bob, 0, -34 + bob, 10, jacket)
    box(x - 9, b - 31, 19, 3, dark)
    panel(x - 4, b - 32, 6, 4, dark, brass)
    line(x + 2, b - 49, x + 2, b - 32, dark)
    const head = x + (profile ? 4 : 0)
    oval(head, b - 59, 7, 9, ink)
    oval(head, b - 58, 6, 7, back ? dark : 0x935e48)
    if (!back) {
      oval(head + (profile ? 3 : 1), b - 58, 4, 5, skin)
      box(head + (profile ? 4 : -3), b - 60, profile ? 3 : 8, 2, dark)
      dot(head + (profile ? 6 : 2), b - 59, ink)
      box(head + (profile ? 6 : 0), b - 58, 2, 2, 0xf3bd86)
      line(head, b - 54, head + 4, b - 54, 0x54382d)
    }
    oval(head - 1, b - 64, 6, 4, 0x33231f)
    line(head - 5, b - 66, head + 2, b - 68, 0x785442)
    if (profile || back) box(head - 6, b - 63, back ? 12 : 5, 7, 0x332421)
    if (!profile) limb(-9, -46 + bob, -11, -32 + bob, 4, jacket)
    limb(profile ? -3 : 9, -46 + bob, profile ? 0 : 11, -35 + bob, 5, jacket)
    limb(profile ? 0 : 11, -35 + bob, profile ? 13 : 6, -40 + bob, 4, 0x897755)
    if (profile || back) {
      const px = x + (profile ? -14 : -8)
      panel(px, b - 52, profile ? 11 : 17, 22, 0x524834, 0x988663)
      panel(px + 1, b - 43, profile ? 9 : 15, 10, 0x65583e, 0x847350)
      box(px + 4, b - 49, 2, 13, dark)
      dot(px + 4, b - 39, brass)
    } else {
      line(x - 6, b - 51, x - 4, b - 35, dark)
      line(x + 6, b - 51, x + 5, b - 41, dark)
    }
    if (!back) {
      const hand = x + (profile ? 13 : 6)
      oval(hand, b - 40, 3, 3, dark)
      box(hand - 1, b - 44, profile ? 10 : 4, 4, ink)
      box(hand + (profile ? 8 : -1), b - 44, profile ? 2 : 4, 4, 0xffe6aa)
    }
  }
}
save('survivor', 11)

// Light textures have a common origin at the centre, pointing to the right.
canvas(512, 512, 256, 256)
for (let x = -256; x < 256; x++) for (let y = -256; y < 256; y++) {
  const d = Math.hypot(x, y) / 256
  const angle = Math.atan2(y, x)
  const cone = Math.exp(-((angle / .29) ** 4)) * .58 + Math.exp(-((angle / .49) ** 2)) * .42
  if (d < 1) dot(x, y, 0xffffff, Math.min(1, d * 26) * cone * (1 - d ** 1.65) ** 2)
}
save('beam', 0)
canvas(256, 256, 128, 128)
for (let x = -128; x < 128; x++) for (let y = -128; y < 128; y++) {
  const d = Math.hypot(x, y) / 128
  if (d < 1) dot(x, y, 0xffffff, (1 - d) ** 2)
}
save('halo', 0)

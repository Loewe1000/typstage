// The three devices as lists of parts. A part knows its outline, its material
// and its shape, not how it is drawn: devices.typ decides that twice over, once
// for each view.
//
//   pts     points, y upwards          m      material, a key of `colors`
//   s       form for the shading: "h" lying cylinder, "v" standing cylinder,
//           "b" ball, "d" disc, "f" flat
//   k       "fl" surface, "ln" line of width w, "glow", "shadow", "txt"
//   shell   housing, see-through in the second view
//   inside  only in the second view; `only` limits a part to one view
//   g, gg   the group motion.js moves, and a hull around several groups

#let n-circle = 56
#let _bezier(a, c, d, b, n: 16) = range(n).map(i => {
  let t = (i + 1) / n
  let u = 1 - t
  let mat(k) = u*u*u*a.at(k) + 3*u*u*t*c.at(k) + 3*u*t*t*d.at(k) + t*t*t*b.at(k)
  (mat(0), mat(1))
})
#let _arc(mx, my, rx, ry, a0, a1, n: 20) = range(n + 1).map(i => {
  let a = a0 + (a1 - a0) * i / n
  (mx + rx * calc.cos(a), my + ry * calc.sin(a))
})
/// Path: (x, y) = line there, ((c1), (c2), (p)) = Bézier there
#let path(start, ..seg) = {
  let p = (start,)
  for s in seg.pos() {
    if type(s.at(0)) == array {
      if s.len() == 3 { p += _bezier(p.last(), ..s) } else { p += s }
    } else { p.push(s) }
  }
  p
}
#let rounded(x0, y0, x1, y1, r) = if r == 0 { ((x0, y0), (x1, y0), (x1, y1), (x0, y1)) } else {
  (_arc(x1 - r, y0 + r, r, r, -90deg, 0deg, n: 6) + _arc(x1 - r, y1 - r, r, r, 0deg, 90deg, n: 6)
    + _arc(x0 + r, y1 - r, r, r, 90deg, 180deg, n: 6) + _arc(x0 + r, y0 + r, r, r, 180deg, 270deg, n: 6))
}

// ───────── Parts ─────────
#let part(pts, m, s: "f", k: "fl", closed: true, w: 0.05, shell: false, inside: false, fine: false) = (
  (pts: pts, m: m, s: s, k: k, closed: closed, w: w, shell: shell, inside: inside, fine: fine),)
#let box-part(x0, y0, x1, y1, m, r: 0, ..a) = part(rounded(x0, y0, x1, y1, r), m, ..a)
#let disc(x, y, r, m, ry: none, ..a) = part(_arc(x, y, r, if ry == none { r } else { ry }, 0deg, 360deg, n: n-circle).slice(0, -1), m, ..a)
#let line-part(pts, m, w: 0.05, ..a) = part(pts, m, k: "ln", closed: false, w: w, ..a)
#let cable(a, c, d, b, m, w: 0.13) = line-part(path(a, (c, d, b)), m, w: w)
#let screw(x, y, r: 0.09, w: 40deg, ..a) = {
  disc(x, y, r, "steel", s: "d", fine: true, ..a)
  line-part(((x - 0.7*r*calc.cos(w), y - 0.7*r*calc.sin(w)), (x + 0.7*r*calc.cos(w), y + 0.7*r*calc.sin(w))), "dark", w: 0.025, fine: true, ..a)
}
#let arrow(pts, w: 0.11) = {
  // Curved arrow with its tip at the end
  let (a, b) = (pts.at(-3), pts.at(-1))
  let (dx, dy) = (b.at(0) - a.at(0), b.at(1) - a.at(1))
  let l = calc.sqrt(dx*dx + dy*dy)
  let (ux, uy) = (dx/l, dy/l)
  line-part(pts, "arrow", w: w)
  part(((b.at(0) - uy*0.22, b.at(1) + ux*0.22), (b.at(0) + ux*0.42, b.at(1) + uy*0.42), (b.at(0) + uy*0.22, b.at(1) - ux*0.22)), "arrow")
}

/// Light bulb in a screw socket, (x, y) = middle of the socket's foot
#let lamp(x, y, lit: true, socket: true) = {
  if lit { part(_arc(x, y + 2.2, 1.75, 1.75, 0deg, 360deg, n: 60), "light", k: "glow") }
  // Glass bulb
  let glass = path((x - 0.3, y + 0.95), ((x - 0.32, y + 1.4), (x - 0.82, y + 1.5), (x - 0.82, y + 2.15)),
    _arc(x, y + 2.15, 0.82, 0.82, 180deg, 0deg, n: 24),
    ((x + 0.82, y + 1.5), (x + 0.32, y + 1.4), (x + 0.3, y + 0.95)))
  part(glass, if lit { "glass-lit" } else { "glass" }, s: "b")
  // Stem, support wires, filament
  part(((x - 0.13, y + 0.95), (x + 0.13, y + 0.95), (x + 0.07, y + 1.55), (x - 0.07, y + 1.55)), "glass", fine: true)
  line-part(((x - 0.05, y + 1.35), (x - 0.12, y + 1.6), (x - 0.4, y + 2.1)), "wire", w: 0.035)
  line-part(((x + 0.05, y + 1.35), (x + 0.12, y + 1.6), (x + 0.4, y + 2.1)), "wire", w: 0.035)
  line-part(range(49).map(i => { let t = i / 48; (x - 0.4 + 0.8*t + 0.035*calc.sin(t*8*360deg), y + 2.1 + 0.12*calc.sin(t*180deg) + 0.075*calc.sin(t*8*360deg + 90deg) - 0.075*calc.cos(0deg)*(1 - calc.sin(t*180deg))) }), "filament", w: 0.05)
  // Shine
  line-part(_arc(x, y + 2.15, 0.62, 0.62, 125deg, 170deg, n: 10), "shine", w: 0.09)
  // Thread and socket
  box-part(x - 0.36, y + 0.62, x + 0.36, y + 1.0, "brass", s: "v", r: 0.04)
  for i in range(3) { line-part(((x - 0.37, y + 0.7 + i*0.1), (x + 0.37, y + 0.75 + i*0.1)), "brass-d", w: 0.035, fine: true) }
  box-part(x - 0.46, y + 0.2, x + 0.46, y + 0.68, "steel", s: "v", r: 0.04)
  for i in range(4) { line-part(((x - 0.45, y + 0.27 + i*0.1), (x + 0.45, y + 0.32 + i*0.1)), "steel-d", w: 0.03, fine: true) }
  if socket {
  box-part(x - 0.85, y, x + 0.85, y + 0.24, "bakelite", s: "h", r: 0.07)
  for sx in (-0.68, 0.68) {
    box-part(x + sx - 0.06, y + 0.2, x + sx + 0.06, y + 0.36, "brass", s: "v")
    box-part(x + sx - 0.14, y + 0.34, x + sx + 0.14, y + 0.48, "brass", s: "v", r: 0.04)
  }
  }
}


/// Name a group of parts
#let g(name, parts) = parts.map(t => t + (g: name))
/// Outer hull around several groups, so they turn translucent as one
#let hull(name, parts) = parts.map(t => t + (gg: name))
/// A face without its edge, an edge without its face (for shapes with a hole)
#let without-edge(parts) = parts.map(t => t + (edge: false))
#let edge-only(parts) = parts.map(t => t + (face: false))
/// Parts that appear only outside (view 0) or only inside (view 1)
#let outside-only(parts) = parts.map(t => t + (only: 0))
#let inside-only(parts) = parts.map(t => t + (inside: true))
#let letter(x, y, s, gr, color: "black", ..a) = part(((x, y),), color, k: "txt", ..a).map(t => t + (text: s, gr: gr))
#let shadow(x0, x1, y, h) = part(_arc((x0 + x1)/2, y, (x1 - x0)/2, h, 0deg, 360deg, n: 60), "shadow", k: "shadow")
#let gear(x, y, r, n, m, ..a) = part(range(n*4).map(i => {
  let w = i*360deg/(n*4)
  let q = if calc.rem(i, 4) < 2 { r + 0.05 } else { r - 0.055 }
  (x + q*calc.cos(w), y + q*calc.sin(w))
}), m, s: "d", inside: true, ..a)

/// A lamp that can be lit: motion.js fades the group "lit" in.
#let lamp-parts(x, y) = {
  let off = lamp(x, y, lit: false)
  let lit = lamp(x, y, lit: true)
  g("lit", lit.filter(t => t.m == "light"))
  for t in off {
    if t.m == "filament" { (t + (m: "wire"),); (t + (g: "lit"),) }
    else if t.m == "glass" and not t.fine { (t,); g("lit", lit.filter(u => u.m == "glass-lit")) }
    else { (t,) }
  }
}

// ═════════ 1 Crank generator ═════════
#let gen-teeth = (34, 10)
#let generator() = {
  // Table: the crank reaches past its edge and turns freely.
  box-part(1.45, -0.42, 11.35, 0.0, "wood", r: 0.04)
  for y in (-0.3, -0.14) { line-part(path((1.6, y), ((4, y + 0.08), (8, y - 0.08), (11.2, y + 0.02))), "wood-d", w: 0.02, fine: true) }
  // Gears
  box-part(1.6, 1.72, 2.95, 1.92, "steel", s: "h", inside: true)
  box-part(2.25, 1.0, 5.1, 1.14, "steel", s: "h", inside: true)
  box-part(2.45, 1.24, 2.75, 2.4, "brass", s: "h", r: 0.03, inside: true)
  for i in range(gen-teeth.at(0)) { g("big" + str(i), line-part(((2.47, 1.82), (2.73, 1.82)), "brass-d", w: 0.03, inside: true, fine: true)) }
  box-part(2.4, 0.9, 2.8, 1.24, "steel", s: "h", r: 0.03, inside: true)
  for i in range(gen-teeth.at(1)) { g("small" + str(i), line-part(((2.42, 1.07), (2.78, 1.07)), "steel-d", w: 0.03, inside: true, fine: true)) }
  // Magnets and rotor: iron core with copper winding along the axis
  box-part(3.2, 1.56, 4.85, 1.9, "magnet-n", r: 0.05, inside: true)
  box-part(3.2, 0.3, 4.85, 0.58, "magnet-s", r: 0.05, inside: true)
  letter(4.02, 1.73, "N", 7.5, color: "ivory", inside: true)
  letter(4.02, 0.44, "S", 7, color: "ivory", inside: true)
  box-part(3.4, 0.68, 4.64, 1.46, "iron", s: "h", r: 0.04, inside: true)
  for i in range(6) { g("bar" + str(i), part(((3.36, 1.0), (4.68, 1.0), (4.68, 1.14), (3.36, 1.14)), "copper", s: "f", inside: true, fine: true)) }
  for x in (3.28, 4.6) { box-part(x, 0.72, x + 0.16, 1.42, "copper", s: "h", r: 0.07, inside: true) }
  box-part(4.98, 0.9, 5.2, 1.24, "brass", s: "h", inside: true)
  for i in range(3) { g("ring" + str(i), line-part(((5.0, 1.07), (5.18, 1.07)), "brass-d", w: 0.03, inside: true, fine: true)) }
  line-part(path((5.08, 1.24), ((5.1, 1.9), (5.2, 2.3), (5.55, 2.35))), "cable-red", w: 0.05, inside: true)
  line-part(path((5.2, 1.05), ((5.3, 1.05), (5.35, 1.15), (5.55, 1.15))), "cable-black", w: 0.05, inside: true)
  // Housing
  box-part(1.95, 0.22, 5.6, 3.2, "blue", r: 0.28, shell: true)
  box-part(2.12, 0.42, 5.43, 3.03, "blue-l", r: 0.2, shell: true, fine: true)
  for i in range(5) { box-part(2.45 + i*0.2, 2.5, 2.55 + i*0.2, 2.86, "dark", r: 0.04, shell: true, fine: true) }
  box-part(3.1, 1.1, 4.75, 2.1, "plate", r: 0.06, shell: true, fine: true)
  disc(3.55, 1.6, 0.29, "plate", shell: true, fine: true)
  letter(3.55, 1.6, "G", 12, shell: true)
  for (y, x) in ((1.78, 4.6), (1.6, 4.6), (1.42, 4.4)) { line-part(((4.05, y), (x, y)), "dark", w: 0.04, shell: true, fine: true) }
  for (sx, sy, sw) in ((2.3, 0.62, 20deg), (5.25, 0.62, 80deg), (2.22, 2.86, 130deg), (5.25, 2.86, 50deg)) { screw(sx, sy, w: sw, shell: true) }
  box-part(1.75, 0.0, 5.8, 0.3, "bakelite", r: 0.08, s: "h")
  // Shaft and crank. The crank is there twice: behind the hub and in front of it.
  let crank(where) = {
    g("arm-" + where, box-part(0.86, 1.45, 1.14, 4.45, "steel", s: "v", r: 0.13))
    g("grip-" + where, {
      box-part(1.14, 4.02, 1.3, 4.3, "steel", s: "h", r: 0.04)
      box-part(0.62, 4.05, 0.9, 4.27, "steel", s: "h")
      part(path((0.7, 3.9), ((0.5, 3.82), (0.2, 3.95), (-0.1, 3.82)), ((-0.6, 3.72), (-0.6, 4.6), (-0.1, 4.5)), ((0.2, 4.37), (0.5, 4.5), (0.7, 4.42))), "wood", s: "h")
      for (a, b) in ((-0.3, 0.5), (-0.1, 0.6)) { line-part(path((a, 4.1 + b*0.12), ((a + 0.3, 4.2 + b*0.1), (a + 0.5, 4.05 + b*0.1), (a + 0.75, 4.12 + b*0.12))), "wood-d", w: 0.02, fine: true) }
    })
  }
  crank("behind")
  box-part(1.72, 1.5, 1.98, 2.14, "steel", s: "h", r: 0.04)
  box-part(0.95, 1.72, 1.74, 1.92, "steel", s: "h")
  box-part(0.72, 1.6, 1.28, 2.04, "steel", s: "h", r: 0.07)
  crank("front")
  g("arrow", arrow(_arc(0.35, 2.0, 0.5, 1.25, 130deg, 285deg, n: 26)))
  // Lamp on its board
  box-part(7.35, 0, 10.55, 0.38, "wood", r: 0.04)
  for y in (0.12, 0.25) { line-part(path((7.45, y), ((8.2, y + 0.07), (9.2, y - 0.07), (10.45, y + 0.02))), "wood-d", w: 0.02, fine: true) }
  lamp-parts(8.95, 0.38)
  // Sockets, plugs, cables
  for (y, m) in ((2.35, "cable-red"), (1.15, "cable-black")) { box-part(5.55, y - 0.2, 5.75, y + 0.2, m, s: "h", r: 0.04) }
  cable((6.4, 2.35), (7.3, 2.35), (6.6, 0.85), (8.15, 0.78), "cable-red")
  line-part(path((6.4, 1.15), ((7.1, 1.1), (6.7, 0.1), (7.4, 0.08)), ((8.3, 0.06), (9.3, 0.04), (10.1, 0.12)), ((10.75, 0.25), (10.5, 0.85), (9.75, 0.78))), "cable-black", w: 0.13)
  for (y, m) in ((2.35, "cable-red"), (1.15, "cable-black")) {
    box-part(5.75, y - 0.13, 6.45, y + 0.13, m, s: "h", r: 0.07)
    for i in range(3) { line-part(((5.95 + i*0.12, y - 0.12), (5.95 + i*0.12, y + 0.12)), "dark", w: 0.025, fine: true) }
  }
}

// ═════════ 2 Wind-up car ═════════
#let wheel-parts(x, y, r, name) = g(name + "-still", {
  disc(x, y, r, "rubber", s: "d")
}) + g(name, for i in range(28) {
  let a = i * 360deg / 28
  line-part(((x + (r - 0.09)*calc.cos(a), y + (r - 0.09)*calc.sin(a)), (x + (r - 0.01)*calc.cos(a), y + (r - 0.01)*calc.sin(a))), "rubber-d", w: 0.035, fine: true)
}) + g(name + "-still", {
  disc(x, y, r*0.7, "ivory", s: "d")
  disc(x, y, r*0.56, "steel", s: "d")
}) + g(name, for i in range(6) {
  let a = i * 60deg + 15deg
  disc(x + r*0.37*calc.cos(a), y + r*0.37*calc.sin(a), r*0.085, "dark", fine: true)
}) + g(name + "-still", disc(x, y, r*0.2, "red", s: "b"))

#let car-measures = (hx: 3.05, vx: 7.55, ry: 0.88, r: 0.88, spring: (5.0, 1.75), pinion: (3.9, 0.98), floor: 24.0)
#let wind-up-car() = {
  let (hx, vx, ry, r) = car-measures
  // Playroom: a plank floor and building blocks the car drives past
  box-part(-14, -0.75, 26, 0.0, "plank", s: "f")
  g("floor", for i in range(-7, 30) {
    let x = i*2.0
    line-part(((x, -0.02), (x - 0.35, -0.73)), "plank-d", w: 0.025, fine: true)
  })
  g("scenery", for k in range(-1, 2) {
    // At the start nothing stands behind the car between -0.5 and 11.5.
    let o = k * car-measures.floor + 11.5
    box-part(o + 0.3, 0, o + 1.5, 1.2, "block-a", r: 0.06, fine: true)
    box-part(o + 1.5, 0, o + 2.7, 1.2, "block-b", r: 0.06, fine: true)
    box-part(o + 0.9, 1.2, o + 2.1, 2.4, "block-c", r: 0.06, fine: true)
    part(((o + 0.9, 2.4), (o + 2.1, 2.4), (o + 1.5, 3.2)), "block-d", fine: true)
    disc(o + 5.6, 0.6, 0.6, "block-b", fine: true, s: "b")
    box-part(o + 8.6, 0, o + 9.2, 2.4, "block-c", r: 0.06, fine: true)
    box-part(o + 10.5, 0, o + 11.1, 2.4, "block-c", r: 0.06, fine: true)
    box-part(o + 8.3, 2.4, o + 11.4, 2.9, "block-a", r: 0.06, fine: true)
  })
  shadow(0.9, 9.9, -0.04, 0.2)
  // Key (turns about the horizontal axis)
  box-part(0.95, 1.65, 1.8, 1.85, "brass", s: "h")
  box-part(0.85, 1.58, 1.13, 1.92, "brass", s: "h", r: 0.05)
  g("key", for v in (1, -1) {
    let wing = path((1.0, 1.75 + v*0.08), ((0.85, 1.75 + v*0.5), (1.05, 1.75 + v*1.05), (0.6, 1.75 + v*1.1)), ((0.0, 1.75 + v*1.12), (0.2, 1.75 + v*0.35), (0.83, 1.75 + v*0.06)))
    // The hole hangs on the outline by a seam and runs the other way round.
    let i = 16
    let hole = _arc(0.61, 1.75 + v*0.72, 0.15, 0.15, v*90deg, v*90deg - v*360deg, n: 30)
    without-edge(part(wing.slice(0, i + 1) + hole + wing.slice(i), "brass", s: "b"))
    edge-only(part(wing, "brass")); edge-only(part(hole, "brass"))
  })
  g("arrow", arrow(_arc(0.5, 1.75, 0.75, 1.5, 60deg, 170deg, n: 24)))
  // Spring drive
  box-part(4.1, 0.95, 6.1, 2.76, "steel-l", r: 0.12, inside: true)
  g("axle-gear", gear(hx, ry, 0.366, 12, "steel"))
  let (px, py) = car-measures.pinion
  g("pinion", { gear(px, py, 0.489, 16, "steel"); disc(px, py, 0.2, "steel-l", s: "d", inside: true, fine: true)
    for i in range(4) { disc(px + 0.31*calc.cos(i*90deg), py + 0.31*calc.sin(i*90deg), 0.07, "dark", inside: true, fine: true) } })
  let (fx, fy) = car-measures.spring
  g("spring-gear", gear(fx, fy, 0.855, 28, "brass"))
  disc(fx, fy, 0.74, "steel-l", s: "f", inside: true)
  g("spring", line-part(range(241).map(i => { let t = i/240; let a = t*5.2*360deg; let q = 0.12 + 0.58*calc.pow(t, 1.5); (fx + q*calc.cos(a), fy + q*calc.sin(a)) }), "spring", w: 0.055, inside: true))
  g("spring-end", disc(fx + 0.7, fy, 0.055, "dark", inside: true, fine: true))
  disc(fx, fy, 0.12, "brass", s: "d", inside: true)
  box-part(1.8, 1.67, 3.95, 1.83, "brass", s: "h", inside: true)
  part(((3.9, 1.53), (4.14, 1.61), (4.14, 1.89), (3.9, 1.97)), "steel", s: "h", inside: true)
  for i in range(8) { g("bevel" + str(i), line-part(((3.91, 1.75), (4.13, 1.75)), "steel-d", w: 0.028, inside: true, fine: true)) }
  // Body
  let floor = 0.78
  let body = path((1.5, floor + 0.2), ((1.35, 1.5), (1.55, 2.3), (2.5, 2.72)),
    ((2.95, 3.05), (3.3, 4.35), (4.55, 4.42)), ((5.2, 4.45), (5.6, 4.42), (5.85, 4.25)),
    ((6.2, 4.0), (6.45, 3.4), (6.75, 2.82)), ((7.7, 2.78), (8.95, 2.65), (9.25, 1.85)), ((9.35, 1.5), (9.3, 1.2), (9.25, floor + 0.2)),
    (8.6, floor), (2.0, floor))
  part(body, "red", s: "h", shell: true)
  part(path((3.35, 2.9), ((3.55, 3.6), (3.8, 4.05), (4.5, 4.08)), (4.6, 4.08), (4.6, 2.9)), "pane", shell: true)
  part(path((4.82, 2.9), (4.82, 4.08), ((5.3, 4.1), (5.55, 4.08), (5.68, 3.95)), ((5.95, 3.65), (6.15, 3.25), (6.3, 2.9))), "pane", shell: true)
  line-part(((3.75, 3.1), (4.05, 3.75)), "shine", w: 0.08, shell: true)
  line-part(((5.0, 3.1), (5.3, 3.75)), "shine", w: 0.08, shell: true)
  line-part(path((5.75, 2.95), ((5.7, 3.15), (5.6, 3.3), (5.45, 3.42))), "dark", w: 0.07, shell: true)
  line-part(path((4.72, 4.2), (4.72, 1.05)), "red-d", w: 0.035, shell: true, fine: true)
  line-part(path((6.42, 2.8), ((6.4, 2.2), (6.35, 1.6), (6.0, 1.05))), "red-d", w: 0.035, shell: true, fine: true)
  line-part(path((2.5, 2.62), ((4.2, 2.76), (6.5, 2.74), (8.6, 2.42))), "chrome", w: 0.07, shell: true)
  outside-only(box-part(4.92, 2.38, 5.35, 2.5, "chrome", s: "h", r: 0.05))
  line-part(path((7.1, 2.68), ((7.3, 2.45), (7.5, 2.35), (7.7, 2.62))), "red-d", w: 0.03, shell: true, fine: true)
  disc(5.58, 1.75, 0.48, "ivory", shell: true, fine: true)
  letter(5.58, 1.75, "7", 17, shell: true)
  // Fenders and running board
  box-part(3.9, 0.72, 6.7, 0.95, "red-d", s: "h", r: 0.05)
  for x in (hx, vx) {
    let n = if x == hx { "fender" } else { none }
    g(n, {
      part(path((x - 1.2, 0.82), ((x - 1.2, 2.35), (x + 1.2, 2.35), (x + 1.2, 0.82)), (x + 0.98, 0.82), ((x + 0.95, 2.0), (x - 0.95, 2.0), (x - 0.98, 0.82))), "red-k", s: "h")
      line-part(path((x - 0.85, 1.6), ((x - 0.45, 2.02), (x + 0.15, 2.04), (x + 0.5, 1.88))), "shine", w: 0.05)
    })
  }
  box-part(8.95, 0.85, 9.6, 1.08, "chrome", s: "h", r: 0.1)
  box-part(1.2, 0.85, 1.85, 1.08, "chrome", s: "h", r: 0.1)
  disc(8.95, 2.12, 0.22, "chrome", ry: 0.3, s: "d")
  disc(9.03, 2.12, 0.15, "headlight", ry: 0.23, s: "b")
  box-part(1.5, 1.95, 1.72, 2.25, "taillight", r: 0.07, s: "b")
  hull("rear-wheel", wheel-parts(hx, ry, r, "wheel-r"))
  wheel-parts(vx, ry, r, "wheel-f")
}

// ═════════ 3 Steam engine ═════════
#let engine = (wheel: (10.4, 2.0), crank: 0.3, rod: 1.76, drive: 0.52, gen: (12.72, 1.32), pulley: 0.32, piston: 1.24)
/// Open belt around two pulleys (outer tangents)
#let belt-points(a, r1, b, r2) = {
  let (dx, dy) = (b.at(0) - a.at(0), b.at(1) - a.at(1))
  let d = calc.sqrt(dx*dx + dy*dy)
  let w = calc.atan2(dx, dy)
  let q = calc.acos((r1 - r2)/d)
  _arc(a.at(0), a.at(1), r1, r1, w + q, w + 360deg - q, n: 30) + _arc(b.at(0), b.at(1), r2, r2, w - q, w + q, n: 24)
}
#let steam() = {
  shadow(0.2, 16.6, -0.02, 0.28)
  for i in range(7) { g("smoke" + str(i), disc(1.06, 6.0, 0.24, "smoke", s: "b")) }
  box-part(0.72, 0.4, 1.4, 5.75, "brick", s: "v")
  for i in range(17) {
    let y = 0.4 + i*0.31
    line-part(((0.72, y), (1.4, y)), "joint", w: 0.025, fine: true)
    for x in (if calc.rem(i, 2) == 0 { (0.95, 1.2) } else { (1.07,) }) { line-part(((x, y), (x, y + 0.31)), "joint", w: 0.025, fine: true) }
  }
  box-part(0.6, 5.6, 1.52, 5.95, "brick", s: "v", r: 0.03)
  // Burner
  box-part(1.5, 0.4, 5.9, 2.15, "stove", r: 0.06)
  for x in (1.75, 5.65) { for y in (0.65, 1.3, 1.95) { disc(x, y, 0.06, "steel", s: "b", fine: true) } }
  box-part(2.3, 0.55, 5.1, 1.75, "firebox", r: 0.12)
  for (i, (x, h)) in ((2.95, 0.85), (3.7, 1.02), (4.45, 0.8)).enumerate() {
    g("flame" + str(i), {
      part(path((x - 0.26, 0.78), ((x - 0.42, 0.78 + h*0.5), (x - 0.02, 0.78 + h*0.5), (x - 0.03, 0.78 + h)), ((x + 0.12, 0.78 + h*0.7), (x + 0.45, 0.78 + h*0.45), (x + 0.26, 0.78))), "flame", s: "b")
      part(path((x - 0.12, 0.78), ((x - 0.2, 0.78 + h*0.3), (x, 0.78 + h*0.3), (x, 0.78 + h*0.55)), ((x + 0.08, 0.78 + h*0.35), (x + 0.2, 0.78 + h*0.25), (x + 0.12, 0.78))), "flame-i")
    })
    box-part(x - 0.24, 0.7, x + 0.24, 0.82, "ivory", r: 0.03, fine: true)
  }
  box-part(2.5, 0.6, 4.9, 0.72, "steel", s: "h", r: 0.03)
  // Boiler
  part(rounded(1.75, 2.25, 5.75, 4.15, 0.5), "steam", inside: true)
  g("water", part(path((1.75, 3.2), ((2.4, 3.28), (2.8, 3.12), (3.5, 3.2)), ((4.2, 3.28), (4.8, 3.12), (5.75, 3.2)), (5.75, 2.75), ((5.75, 2.4), (5.6, 2.25), (5.25, 2.25)), (2.25, 2.25), ((1.9, 2.25), (1.75, 2.4), (1.75, 2.75))), "water", inside: true))
  for (i, (x, y, r)) in ((2.4, 2.5, .07), (2.7, 2.85, .1), (3.1, 2.55, .08), (3.4, 2.95, .11), (3.8, 2.6, .07), (4.1, 2.9, .09), (4.5, 2.5, .08), (4.8, 2.9, .11), (5.2, 2.65, .08), (2.2, 3.0, .07), (3.6, 2.45, .09), (5.0, 2.4, .07)).enumerate() { g("bubble" + str(i), disc(x, y, r, "bubble", s: "b", inside: true, fine: true)) }
  for (i, x) in (2.1, 2.75, 3.4, 4.1, 4.75, 5.35).enumerate() { g("wisp" + str(i), line-part(path((x, 3.35), ((x + 0.2, 3.5), (x - 0.2, 3.65), (x, 3.85))), "wisp", w: 0.08, inside: true)) }
  box-part(1.65, 2.1, 5.85, 4.25, "brass", s: "h", r: 0.55, shell: true)
  for x in (2.3, 5.2) { outside-only(box-part(x - 0.1, 2.08, x + 0.1, 4.27, "brass-k", s: "h", r: 0.02))
    for y in (2.5, 3.2, 3.9) { disc(x, y, 0.045, "brass-d", shell: true, fine: true) } }
  outside-only({
    disc(3.75, 3.1, 0.5, "brass-k", s: "d")
    disc(3.75, 3.1, 0.37, "glass")
    part(path((3.385, 3.15), ((3.6, 3.2), (3.8, 3.1), (4.115, 3.15)), _arc(3.75, 3.1, 0.37, 0.37, 8deg, -188deg, n: 22)), "water")
    for i in range(6) { let a = i*60deg + 30deg; disc(3.75 + 0.435*calc.cos(a), 3.1 + 0.435*calc.sin(a), 0.035, "dark", fine: true) }
  })
  // Safety valve, whistle
  box-part(2.75, 4.2, 3.05, 4.5, "brass", s: "v")
  box-part(2.62, 4.45, 3.18, 4.6, "brass", s: "v", r: 0.04)
  line-part(range(33).map(i => (2.9 + 0.13*calc.sin(i*360deg/8), 4.6 + i*0.4/32)), "steel", w: 0.04)
  disc(2.9, 5.1, 0.14, "brass", s: "b")
  box-part(3.75, 4.2, 3.93, 4.55, "brass", s: "v")
  box-part(3.66, 4.5, 4.02, 5.1, "brass", s: "v", r: 0.06)
  line-part(((3.66, 4.68), (4.02, 4.68)), "dark", w: 0.05, fine: true)
  line-part(((3.93, 4.4), (4.3, 4.52)), "steel", w: 0.06)
  // Steam pipe: enters the cylinder to the left of the piston
  let pipe = path((4.75, 4.25), (4.75, 4.6), ((4.75, 5.0), (4.85, 5.1), (5.25, 5.1)), (6.32, 5.1), ((6.72, 5.1), (6.82, 5.0), (6.82, 4.6)), (6.82, 2.5))
  line-part(pipe, "copper", w: 0.2)
  g("steam-flow", line-part(pipe, "wisp", w: 0.09, inside: true, fine: true))
  box-part(4.58, 4.2, 4.92, 4.42, "brass", s: "v", r: 0.03)
  box-part(6.65, 2.42, 6.99, 2.64, "brass", s: "v", r: 0.03)
  // Pedestal and cylinder
  box-part(6.45, 0.4, 8.05, 0.62, "stove", s: "h")
  part(((6.75, 0.6), (7.75, 0.6), (7.5, 1.55), (7.0, 1.55)), "stove")
  box-part(6.55, 1.6, 8.0, 2.4, "cylinder-bore", inside: true)
  g("cylinder-steam", box-part(6.6, 1.6, 7.3, 2.4, "vapour", inside: true, fine: true))
  g("piston-rod", box-part(7.4, 1.93, 8.0, 2.07, "steel", s: "h", inside: true))
  g("piston", { box-part(7.275, 1.6, 7.525, 2.4, "steel", s: "h", inside: true)
    for y in (1.75, 2.25) { line-part(((7.28, y), (7.52, y)), "steel-d", w: 0.03, inside: true, fine: true) } })
  box-part(6.5, 1.52, 8.05, 2.48, "brass", s: "h", r: 0.05, shell: true)
  box-part(6.38, 1.42, 6.6, 2.58, "brass-k", s: "h", r: 0.04)
  box-part(7.95, 1.42, 8.17, 2.58, "brass-k", s: "h", r: 0.04)
  // Flywheel
  let (fx, fy) = engine.wheel
  part(((9.95, 0.4), (10.85, 0.4), (10.6, 2.1), (10.2, 2.1)), "stove")
  g("spokes", for i in range(6) { let a = i*60deg; let (c, s) = (calc.cos(a), calc.sin(a)); part(((fx + 0.2*c - 0.1*s, fy + 0.2*s + 0.1*c), (fx + 1.25*c - 0.06*s, fy + 1.25*s + 0.06*c), (fx + 1.25*c + 0.06*s, fy + 1.25*s - 0.06*c), (fx + 0.2*c + 0.1*s, fy + 0.2*s - 0.1*c)), "wheel-red", s: "f") })
  without-edge(part(_arc(fx, fy, 1.5, 1.5, 0deg, 360deg, n: 72) + _arc(fx, fy, 1.18, 1.18, 360deg, 0deg, n: 72), "wheel-red", s: "d"))
  edge-only(disc(fx, fy, 1.5, "wheel-red")); edge-only(disc(fx, fy, 1.18, "wheel-red"))
  g("spokes", for i in range(6) { let a = i*60deg + 30deg; disc(fx + 1.34*calc.cos(a), fy + 1.34*calc.sin(a), 0.045, "red-d", fine: true) })
  // Generator: closed outside, magnets and rotor inside
  let (gx, gy) = engine.gen
  g("magnets", {
    part(_arc(gx, gy, 0.64, 0.64, 125deg, 235deg, n: 18) + _arc(gx, gy, 0.52, 0.52, 235deg, 125deg, n: 18), "magnet-n", inside: true)
    part(_arc(gx, gy, 0.64, 0.64, -55deg, 55deg, n: 18) + _arc(gx, gy, 0.52, 0.52, 55deg, -55deg, n: 18), "magnet-s", inside: true)
  })
  disc(gx, gy, 0.49, "iron", s: "d", inside: true)
  g("rotor", for i in range(8) { let a = i*45deg; disc(gx + 0.405*calc.cos(a), gy + 0.405*calc.sin(a), 0.065, "copper", s: "b", inside: true, fine: true) })
  box-part(12.0, 0.4, 13.45, 2.05, "green", r: 0.2, shell: true)
  for i in range(4) { line-part(((13.12, 0.7 + i*0.14), (13.34, 0.7 + i*0.14)), "dark", w: 0.045, shell: true, fine: true) }
  box-part(11.9, 0.36, 13.55, 0.55, "stove", s: "h")
  // Pulleys and belt
  disc(fx, fy, engine.drive + 0.03, "brass", s: "d")
  disc(gx, gy, engine.pulley, "brass", s: "d")
  g("pulley", for i in range(3) { let a = i*120deg + 90deg; disc(gx + 0.19*calc.cos(a), gy + 0.19*calc.sin(a), 0.055, "dark", fine: true) })
  disc(gx, gy, 0.08, "dark", fine: true)
  let belt = belt-points((fx, fy), engine.drive, (gx, gy), engine.pulley)
  part(belt, "leather", k: "ln", w: 0.08)
  g("belt", part(belt, "leather-l", k: "ln", w: 0.03, fine: true))
  disc(fx, fy, 0.4, "steel", s: "d")
  // The axle ends in the disc. The crank pin stands in front of it, so the connecting rod passes over the axle.
  disc(fx, fy, 0.1, "brass", s: "d")
  // Piston rod, crosshead, connecting rod (motion.js sets their geometry)
  let k = engine.crank
  g("slide-rod", box-part(8.15, 1.92, 8.7, 2.08, "steel", s: "h"))
  g("rod", part(((8.7, 2.09), (fx, fy + k + 0.09), (fx, fy + k - 0.09), (8.7, 1.91)), "steel", s: "h"))
  g("crosshead", { box-part(8.53, 1.82, 8.87, 2.18, "steel", s: "h", r: 0.05); disc(8.7, 2.0, 0.07, "dark", fine: true) })
  g("crank-pin", { disc(fx, fy + k, 0.15, "brass", s: "d"); disc(fx, fy + k, 0.06, "dark", fine: true) })
  g("arrow", arrow(_arc(fx, fy, 1.82, 1.82, 125deg, 60deg, n: 24)))
  // Lamp and cables
  cable((13.45, 1.65), (13.85, 1.7), (13.9, 0.82), (14.62, 0.82), "cable-red", w: 0.08)
  lamp-parts(15.3, 0.4)
  line-part(path((13.45, 0.9), ((13.75, 0.85), (13.8, 0.49), (14.3, 0.48)), ((14.9, 0.47), (15.6, 0.47), (16.0, 0.5)), ((16.4, 0.55), (16.35, 0.85), (16.0, 0.82))), "cable-black", w: 0.08)
  box-part(0.2, 0.0, 16.6, 0.42, "wood", r: 0.05)
  for y in (0.12, 0.27) { line-part(path((0.3, y), ((4, y + 0.1), (8, y - 0.1), (16.5, y + 0.03))), "wood-d", w: 0.02, fine: true) }
}
#let devices = (generator: generator, car: wind-up-car, steam: steam)

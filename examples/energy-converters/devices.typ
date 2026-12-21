// From parts to the shapes of `model()`. View 0 is the textbook drawing, view 1
// looks through the housing. Drawing, cross-fade, camera and labels are the
// package's business; motion.js holds nothing but the mechanics.
#import "@preview/typstage:0.5.1": model, model-still, shape
#import "parts.typ": devices, engine, car-measures, gen-teeth

// ───────── Colours ─────────
#let colors = (
  blue: rgb("#2f73ad"), blue-l: rgb("#4389c3"), dark: rgb("#26282c"), plate: rgb("#f3f1e8"), ivory: rgb("#f5f3ec"),
  steel: rgb("#aeb6bd"), steel-d: rgb("#6c757d"), steel-l: rgb("#d5dade"), chrome: rgb("#c9d1d8"), iron: rgb("#7d858c"),
  brass: rgb("#d9a83c"), brass-d: rgb("#94691a"), brass-k: rgb("#c4902c"), copper: rgb("#c4703a"), wire: rgb("#70767c"),
  wood: rgb("#c8935a"), wood-d: rgb("#8d5c2e"), bakelite: rgb("#3c3a3b"), rubber: rgb("#35363a"), rubber-d: rgb("#101113"),
  red: rgb("#d0352c"), red-d: rgb("#8d1c17"), red-k: rgb("#c22c25"), wheel-red: rgb("#c9382e"), green: rgb("#3f8a5c"),
  cable-red: rgb("#d22f2a"), cable-black: rgb("#2b2b2e"), magnet-n: rgb("#d13b32"), magnet-s: rgb("#3c9a55"),
  glass: rgb("#e3eff5"), glass-lit: rgb("#ffe98a"), filament: rgb("#f07a12"), light: rgb("#ffd84a"), shine: white,
  pane: rgb("#bcdcec"), headlight: rgb("#fff0b0"), taillight: rgb("#e2382c"), hole: white, spring: rgb("#4d6f93"),
  brick: rgb("#b5573c"), joint: rgb("#e6cdb8"), stove: rgb("#4a4d52"), firebox: rgb("#2a1611"), flame: rgb("#f58a1c"), flame-i: rgb("#ffe066"),
  smoke: rgb("#d4d7da"), steam: rgb("#e9eff2"), water: rgb("#5ba9d6"), bubble: rgb("#d9f0fb"), leather: rgb("#7a4a26"), arrow: rgb("#1f5fa8"),
  black: luma(30), shadow: luma(60), wisp: white, vapour: rgb("#bfe0f2"), cylinder-bore: rgb("#eef1f2"),
  leather-l: rgb("#c48a55"), plank: rgb("#ead9c0"), plank-d: rgb("#c9ae88"),
  block-a: rgb("#f3d9a4"), block-b: rgb("#c9dcec"), block-c: rgb("#d5e6cf"), block-d: rgb("#f0cdc6"),
)
#let mat(m) = rgb(colors.at(m))
#let see-through = ("glass", "glass-lit", "pane", "smoke")
#let axis(s) = if s == "v" { 0deg } else { 90deg }
#let shaded(c, s) = {
  if s == "b" { gradient.radial((c.lighten(55%), 0%), (c.lighten(10%), 45%), (c.darken(18%), 100%), center: (36%, 30%), radius: 78%) }
  else if s == "d" { gradient.linear(c.lighten(30%), c, c.darken(14%), angle: 55deg) }
  else if s == "f" { gradient.linear(c.lighten(12%), c.darken(6%), angle: 90deg) }
  else { gradient.linear((c.darken(8%), 0%), (c.lighten(38%), 24%), (c, 58%), (c.darken(24%), 100%), angle: axis(s)) }
}
#let line-style(c, w) = (c: c, w: w)

// ───────── How a part is painted in either view ─────────
// One coat of paint: f fill | none, s stroke | none, d shift
#let glow-fill(rim) = gradient.radial((rgb("#ffe27a"), 0%), (rgb("#fff0b5").transparentize(15%), 50%), (rim, 100%))
#let shadow-fill = gradient.radial((luma(40).transparentize(62%), 0%), (luma(40).transparentize(75%), 55%), (luma(60).transparentize(100%), 100%))
#let raw-paints(t, look) = {
  let c = mat(t.m)
  let b(fill, s, d: (0, 0)) = ((f: fill, s: s, d: d),)
  if t.k == "shadow" { return b(shadow-fill, none) }
  if t.m.starts-with("block") or t.m.starts-with("plank") {
    if t.k == "ln" { return b(none, line-style(c, t.w)) }
    return b(if t.s == "b" { shaded(c, "b") } else { c }, if t.m == "plank" { none } else { line-style(c.darken(18%), 0.025) })
  }
  ()
  if look == 0 {
    if t.inside { return () }
    if t.k == "glow" { b(glow-fill(rgb("#fff6d8").transparentize(100%)), none) }
    else if t.k == "ln" {
      if t.w >= 0.06 and t.m not in ("shine", "arrow") { b(none, line-style(c.darken(62%), t.w + 0.055)) }
      b(none, line-style(if t.m == "shine" { white.transparentize(15%) } else { c }, t.w))
      if t.w >= 0.1 and t.m not in ("shine", "arrow") { b(none, line-style(c.lighten(45%), t.w * 0.28), d: (-0.012, 0.02)) }
    } else {
      let fl = if t.m in see-through { shaded(c.transparentize(if t.m == "glass-lit" { 5% } else { 25% }), t.s) } else { shaded(c, t.s) }
      if t.m == "arrow" or t.m.starts-with("flame") { fl = c }
      b(fl, if t.m == "arrow" { none } else { line-style(c.darken(if t.m in ("ivory", "plate", "glass", "smoke", "hole", "glass-lit") { 55% } else { 62% }), if t.fine { 0.022 } else { 0.042 }) })
    }
  } else {
    let outline = rgb("#23405c")
    if t.at("only", default: none) == 0 { return () }
    if t.k == "glow" { b(glow-fill(white.transparentize(100%)), none) }
    else if t.shell {
      if t.fine { }
      else if t.k == "ln" { b(none, line-style(outline.transparentize(45%), 0.025)) }
      else { b(gradient.linear((white.transparentize(45%), 0%), (c.lighten(30%).transparentize(84%), 30%), (c.transparentize(80%), 100%), angle: 75deg), line-style(c.darken(25%), 0.05)) }
    } else if t.k == "ln" {
      if t.w >= 0.06 and t.m not in ("shine", "arrow", "wisp") { b(none, line-style(outline, t.w + 0.04)) }
      b(none, line-style(if t.m == "wisp" { c.transparentize(15%) } else { c }, t.w))
    } else {
      let fl = if t.m in see-through { c.transparentize(30%) } else if t.m in ("arrow", "water", "steam", "flame", "flame-i", "hole", "cylinder-bore", "vapour") { c } else { shaded(c.lighten(if t.inside { 5% } else { 18% }), t.s) }
      b(fl, if t.m in ("arrow", "vapour") { none } else { line-style(outline, if t.fine { 0.016 } else { 0.028 }) })
    }
  }
}
#let paints(t, look) = raw-paints(t, look).map(b => b + (
  f: if t.at("face", default: true) { b.f } else { none }, s: if t.at("edge", default: true) { b.s } else { none }))
#let text-shown(t, look) = if look == 0 { not t.inside } else { t.inside }

// ───────── Parts as shapes ─────────
#let shapes(name) = (devices.at(name))().map(t => {
  let common = (closed: t.closed, group: t.at("g", default: none), parent: t.at("gg", default: none))
  if t.k == "txt" {
    let where = (0, 1).filter(look => text-shown(t, look))
    if where == () { () } else { shape(..t.pts, label: t.text, size: t.gr / 28.35, fill: mat(t.m), view: if where.len() == 2 { auto } else if where == (0,) { 0 } else { 1 }, ..common) }
  } else {
    let coats = (0, 1).map(look => paints(t, look).map(b =>
      (view: look, fill: b.f, stroke: if b.s == none { none } else { (paint: b.s.c, thickness: b.s.w) }, shift: b.d))).join()
    if coats == () { () } else { shape(..t.pts, paint: coats, ..common) }
  }
}).join()

// ───────── The still ─────────
/// What stands differently in the still than in the raw geometry
#let pose(name, t, lit, look) = {
  let n = t.group
  if n == none { return t }
  if n == "lit" and not lit { return none }
  if n.starts-with("flame") and not lit { return none }
  if n == "arrow" and look == 1 { return none }
  if n.ends-with("-behind") { return none }
  let moved(dx, dy) = t + (points: t.points.map(p => (p.at(0) + dx, p.at(1) + dy)))
  let ridge(prefix, count, y, r, ..rest) = if n.starts-with(prefix) and n.slice(prefix.len()).match(regex("^\d+$")) != none {
    let a = int(n.slice(prefix.len())) * 360deg / count + 4deg
    if calc.sin(a) < 0.05 { none } else { t + (points: t.points.map(p => (p.at(0), y + r*calc.cos(a)))) }
  } else { t }
  if name == "generator" {
    if n.starts-with("big") { return ridge("big", gen-teeth.at(0), 1.82, 0.57) }
    if n.starts-with("small") { return ridge("small", gen-teeth.at(1), 1.07, 0.16) }
    if n.starts-with("ring") { return ridge("ring", 3, 1.07, 0.16) }
    if n.starts-with("bar") {
      let i = int(n.slice(3))
      if i > 2 { return none }
      let m = -60deg + i*60deg
      let (u, o) = (1.07 + 0.39*calc.sin(m - 15deg), 1.07 + 0.39*calc.sin(m + 15deg))
      return t + (points: ((3.36, u), (4.68, u), (4.68, o), (3.36, o)))
    }
  }
  if name == "car" and n.starts-with("bevel") { return ridge("bevel", 8, 1.75, 0.17) }
  if name == "steam" and n.starts-with("smoke") {
    let i = int(n.slice(5))
    if not lit or i > 2 { return none }
    return moved((0.0, -0.25, 0.14).at(i), (0.35, 0.75, 1.1).at(i))
  }
  if name == "steam" and not lit and (n.starts-with("bubble") or n.starts-with("wisp") or n == "steam-flow") { return none }
  t
}
/// All parts at rest, the way they stand in the still
#let posed(name, parts, lit: true, view: 0) = parts.map(t => pose(name, t, lit, view)).filter(t => t != none).map(t => {
  let faint = if view == 0 { 1 } else if t.parent == "rear-wheel" { 0.3 } else if t.group in ("fender", "scenery") { 0.45 } else { 1 }
  t + (opacity: faint)
})
#let style = (font: "Fira Sans", ink: rgb("#1c2230"), background: white)
#let still-of(name, view-box, width, height) = model-still(posed(name, shapes(name)), camera: view-box, width: width, height: height, ..style)

// ───────── On the slide ─────────
#let measures = (steam: engine, car: car-measures, generator: (teeth: gen-teeth))
/// One running device on a slide. Everything not named here goes to `model`.
///   state   running, fire, steam (0 or 1), spring ("idle", "wound", "winding",
///           "driving", "loop")
///   paper   the view on paper, if it is not the one the slide starts with
#let device(name, id: "device", view: 0, state: (:), paper: auto, ..rest) = {
  let paper = if paper == auto { view } else { paper }
  model(id, shapes(name), key: name, view: view,
    state: (running: 0, fire: 0, steam: 0, spring: "idle") + state,
    motion: read("motion.js"), data: measures.at(name) + (device: name),
    still: (view: paper, pose: t => posed(name, t, view: paper)),
    ..style, ..rest)
}

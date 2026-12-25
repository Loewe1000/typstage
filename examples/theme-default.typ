// themes.default: a talk in a bright room.
//
// "How GPS Knows Where You Are": ranging, trilateration, and the fourth
// satellite that solves for time instead of place.
//
//   typst compile theme-default.typ theme-default.html --format html --features html
//   typst compile theme-default.typ theme-default.pdf

#import "@preview/typstage:0.7.0": *

// A theme is a dictionary, so its colours are available to our own drawings.
#let t = themes.default

// Three meaning colours, fixed once here and handed to every drawing and card
// that needs them. Nothing below reaches for a colour of its own.
#let ring = rgb("#3a6ea5") // a satellite and the range ring it draws
#let sky = rgb("#eef2f7") // the panel every drawing sits on
#let fix = t.accent // a candidate position, and the fix
#let faster = rgb("#6f8f57") // a clock that runs fast (gravity)
#let slower = rgb("#8a5a9e") // a clock that runs slow (speed)

#show: presentation.with(
  theme: t,
  title: [How GPS Knows Where You Are],
  subtitle: [Four satellites, three unknowns, and a clock nobody trusts],
  author: [Institute of Geodesy],
  date: [17 April 2026],
  transition: "slide",
)


// ═══════════════════════════════════════════════════════════════════════════
//  The map view
// ═══════════════════════════════════════════════════════════════════════════
//
// One drawing serves two slides: the construction on "Each range is a ring"
// and the flipbook on "A millisecond is three hundred kilometres". That reuse
// is the point. When the picture comes back with the rings pulled apart, the
// audience already knows what it is looking at and can spend its attention on
// what changed.
//
// Everything is in plain numbers of points and multiplied by `1pt` where it is
// placed. `calc.sqrt` will not take a length, and carrying units through the
// geometry below would mean converting back and forth at every step.

#let map-w = 500.0
#let map-h = 316.0

// Three satellites and the receiver. The receiver's position is chosen first;
// the ranges then follow from it, so the rings meet exactly by construction
// and no radius has to be tuned by hand.
//
// The positions are picked so that every ring fits inside the panel and
// visibly *encircles* its own satellite: cut off at the edge, the rings read as
// three loose curves that happen to cross rather than as three distances.
#let sats = ((152.0, 118.0), (336.0, 116.0), (248.0, 230.0))
#let me = (250.0, 156.0)

#let dist(a, b) = calc.sqrt(
  calc.pow(b.at(0) - a.at(0), 2) + calc.pow(b.at(1) - a.at(1), 2),
)
#let ranges = sats.map(s => dist(s, me))

// Where two rings cross. `side` picks which of the two crossings: +1 is the
// one the receiver is standing on, -1 the other candidate.
//
// Computed rather than written down: the second crossing of rings 1 and 2 is
// what the middle panel of the construction marks, and if a satellite is ever
// moved, a hand-copied coordinate would quietly point at nothing.
#let cross(a, ra, b, rb, side) = {
  let dx = b.at(0) - a.at(0)
  let dy = b.at(1) - a.at(1)
  let d = calc.sqrt(dx * dx + dy * dy)
  let m = (d * d + ra * ra - rb * rb) / (2 * d)
  let h = calc.sqrt(calc.max(ra * ra - m * m, 0.0))
  let (ux, uy) = (dx / d, dy / d)
  (a.at(0) + m * ux - side * h * uy, a.at(1) + m * uy + side * h * ux)
}

#let ghost = cross(sats.at(0), ranges.at(0), sats.at(1), ranges.at(1), -1)

// A dot at `p`, either hollow (a candidate) or filled (the answer). Called
// `mark`, not `dot`: a `#let dot` at the top of a deck shadows Typst's own
// `dot` inside every equation further down, and `c dot.op Delta t` then fails
// with "cannot access fields on user-defined functions".
#let mark(p, solid: false) = place(
  dx: (p.at(0) - 9) * 1pt,
  dy: (p.at(1) - 9) * 1pt,
  circle(radius: 9pt, fill: if solid { fix } else { white }, stroke: 3pt + fix),
)

// Words on a drawing sit on a white patch: a ring may run underneath.
#let tag(size: 18pt, colour: t.ink, body) = box(
  fill: white, inset: (x: 9pt, y: 6pt), radius: 3pt,
  text(size: size, weight: 500, fill: colour, body),
)

#let numbered(p, n) = place(
  dx: (p.at(0) - 15) * 1pt,
  dy: (p.at(1) - 15) * 1pt,
  circle(
    radius: 15pt, inset: 0pt, fill: ring, stroke: 3pt + sky,
    align(center + horizon, text(size: 17pt, weight: "bold", fill: white,
      top-edge: "bounds", bottom-edge: "bounds", str(n))),
  ),
)

/// The panel itself.
///
/// `rings` is how many satellites are drawn, `bias` is added to every radius.
/// That single number is the whole clock story: at `0.0` the rings meet, and
/// at anything else they do not.
#let map-frame(rings: 3, bias: 0.0, candidates: (), fix-at: none, readout: none) = box(
  width: map-w * 1pt,
  height: map-h * 1pt,
  clip: true,
  {
    place(rect(width: 100%, height: 100%, fill: sky, stroke: none))
    for i in range(rings) {
      let s = sats.at(i)
      let r = ranges.at(i) + bias
      if r > 0 {
        place(
          dx: (s.at(0) - r) * 1pt,
          dy: (s.at(1) - r) * 1pt,
          circle(radius: r * 1pt, fill: none, stroke: 3pt + ring),
        )
      }
    }
    for p in candidates { mark(p) }
    if fix-at != none { mark(fix-at, solid: true) }
    // The satellites go on top of their own rings: a ring passing through the
    // marker of another satellite would read as the two touching.
    for i in range(rings) { numbered(sats.at(i), i + 1) }
    if readout != none { place(bottom + left, dx: 12pt, dy: -12pt, readout) }
  },
)


// ═══════════════════════════════════════════════════════════════════════════

= Distance from a clock

== What a satellite actually sends

#speaker-note[
  The point people miss: the satellite is not answering a question. It is
  shouting into the dark, and the arithmetic happens entirely in the listener's
  pocket. Its orbit is good to a metre or two, its time comes from an atomic
  clock on board.
]

// The message, drawn once across the whole slide. The parts have a fixed place
// in one box and arrive as `anim`s: `place` takes up no room, so nothing that
// already stands is moved. Explicit `at:` on each, because inside a `place`
// the automatic step cursor has no reliable order to run in.
#let satellite = box(width: 104pt, height: 56pt, {
  let panel = grid(columns: (15pt,) * 2, rows: (17pt,) * 2, gutter: 2pt,
                   ..range(4).map(_ => rect(width: 100%, height: 100%, fill: ring, stroke: none)))
  place(horizon + left, rect(width: 100%, height: 4pt, fill: t.ink, stroke: none))
  place(horizon + left, panel)
  place(horizon + right, panel)
  place(center + horizon, rect(width: 28pt, height: 50pt, fill: t.ink, stroke: none))
})
#let phone = box(width: 62pt, height: 112pt, fill: t.ink, radius: 9pt, inset: 6pt, {
  place(rect(width: 100%, height: 100%, radius: 4pt, fill: white, stroke: none))
  place(center + horizon, circle(radius: 9pt, fill: fix, stroke: none))
})

#box(width: 778pt, height: 226pt, fill: sky, clip: true, {
  // Wavefronts: circles about the satellite, seen through a window between the
  // sender and the listener.
  place(dx: 158pt, dy: 12pt, box(width: 490pt, height: 148pt, clip: true,
    for i in range(2, 11) {
      let r = 40pt + i * 52pt
      place(dx: 88pt - 158pt - r, dy: 74pt - r,
            circle(radius: r, stroke: 2.5pt + ring.lighten(52%)))
    }))
  place(dx: 36pt, dy: 58pt, satellite)
  place(dx: 672pt, dy: 30pt, phone)
  place(dx: 200pt, dy: 30pt, anim(at: 2, enter: "fade",
    tag(size: 22pt)[*Where I am:* my own orbit]))
  place(dx: 200pt, dy: 94pt, anim(at: 3, enter: "fade",
    tag(size: 22pt)[*What time it is:* my atomic clock]))
  place(dx: 88pt, dy: 170pt, anim(at: 4, enter: "fade", box(width: 615pt, height: 44pt, {
    place(horizon, line(length: 100%, stroke: 3pt + fix))
    for x in (0pt, 612pt) {
      place(horizon, dx: x, line(length: 26pt, angle: 90deg, stroke: 3pt + fix))
    }
    place(center + horizon, box(fill: sky, inset: (x: 14pt), text(
      size: 24pt, weight: "bold", fill: fix)[range = travel time × speed of light]))
  })))
})

#v(6pt)

#anim(
  callout(title: [Nothing in it is about you])[
    The satellite does not know you are listening.
  ],
  at: 5,
  enter: "rise",
)

== Each range is a ring

#speaker-note[
  Say out loud that this is a flat slice, schematic and not to scale. Spheres
  come on the next slide. Nobody is confused by the simplification if it is
  named.
]

// Two `alternatives` on the same `start:`. The picture and the sentence about
// it change together, on one step. Written as one alternatives each rather
// than three anims, because the whole claim is that it is *the same picture*
// with one more constraint: same box, same place, nothing around it moving.
#side-by-side(
  split: (auto, 1fr),
  gutter: 24pt,
  alternatives(
    start: 1,
    align: center + horizon,
    map-frame(rings: 1),
    map-frame(rings: 2, candidates: (me, ghost)),
    // The rejected candidate stays on the panel, still hollow: the sentence
    // says the third ring passes through one of *them*, and it can only say
    // that while both are still visible.
    map-frame(rings: 3, candidates: (ghost,), fix-at: me),
  ),
  alternatives(
    start: 1,
    [*One range.* You are somewhere on this ring.],
    [*Two ranges.* The rings cross in two places. Which one is you?],
    [*Three ranges.* Only one of the two crossings lies on all three rings.

     #text(size: 1.3em, weight: "bold", fill: fix)[That is you.]],
  ),
)

== Two answers, one of them absurd

#speaker-note[
  The lift from flat to solid: every ring becomes a sphere, and three spheres
  still leave two points. They are mirror images in the plane of the three
  satellites, which is why one is on the ground and the other far out in space.
]

// A quiet slide between the construction and the flipbook, with no steps: it
// carries a step of *understanding* rather than of sequence, and an animation
// here would only invite the audience to watch instead of think.
//
// Seen edge-on, the plane through the three satellites is a line, and the two
// points that have the right distance to all three are mirror images in it. The
// second one is computed from that rather than placed by eye.
#let in-space = {
  let (w, h) = (440.0, 316.0)
  let (a, b) = ((70.0, 172.0), (370.0, 136.0))
  let you = (236.0, 262.0)
  let (dx, dy) = (b.at(0) - a.at(0), b.at(1) - a.at(1))
  let along = ((you.at(0) - a.at(0)) * dx + (you.at(1) - a.at(1)) * dy) / (dx * dx + dy * dy)
  let foot = (a.at(0) + along * dx, a.at(1) + along * dy)
  let far = (2 * foot.at(0) - you.at(0), 2 * foot.at(1) - you.at(1))
  let on(f) = (a.at(0) + f * dx, a.at(1) + f * dy)
  let p(q) = (q.at(0) * 1pt, q.at(1) * 1pt)
  box(width: w * 1pt, height: h * 1pt, fill: sky, clip: true, {
    // The Earth: only its uppermost part reaches into the picture.
    place(dx: (w / 2 - 420) * 1pt, dy: 260pt, circle(radius: 420pt, fill: ring.lighten(62%)))
    place(line(start: p(on(-0.16)), end: p(on(1.16)),
               stroke: (paint: t.muted, thickness: 2pt, dash: "dashed")))
    for f in (0.0, 0.42, 1.0) {
      for q in (you, far) {
        place(line(start: p(on(f)), end: p(q), stroke: 1.6pt + ring.lighten(25%)))
      }
    }
    for (i, f) in (0.0, 0.42, 1.0).enumerate() { numbered(on(f), i + 1) }
    mark(far)
    mark(you, solid: true)
    place(dx: (far.at(0) + 16) * 1pt, dy: (far.at(1) - 16) * 1pt, tag[far out in space])
    place(dx: (you.at(0) + 16) * 1pt, dy: (you.at(1) + 4) * 1pt,
          text(size: 20pt, weight: "bold", fill: t.ink)[you])
  })
}

#side-by-side(
  split: (auto, 1fr),
  gutter: 24pt,
  in-space,
  [
    In space every ring becomes a *sphere*. Three spheres meet in *two* points.

    One is on the ground. Throw the other away.

    #card(title: [So we are finished?])[
      Three satellites, three ranges, one position.
    ]
  ],
)


= The clock in your pocket

== A millisecond is three hundred kilometres

#speaker-note[
  Let the loop run twice before saying anything. The rings only agree for a
  fraction of a second each time round, and that is the whole slide: agreement
  is a knife-edge in one number nobody has measured. Your phone keeps time with
  a quartz crystal, and a millisecond off is nothing unusual.
]

// The bias sweeps through zero and back, twice per loop. Written from a sine
// so that frame 0 and the frame after the last are the same state. `flipbook`
// places its frames at `i / frames` when looping, which lands just short of
// the full turn and closes the loop without a repeated frame.
//
// A still picture cannot make this argument. It can show rings that meet or
// rings that do not; it cannot show that the difference between the two is one
// continuous number passing through zero.
#let clock-frame(frac) = {
  let ms = 0.5 * calc.sin(2 * calc.pi * frac)
  let agree = calc.abs(ms) < 0.03
  // Two decimals by hand: `str(calc.round(0.5, digits: 2))` gives "0.5", and a
  // readout whose width jumps around draws the eye to the wrong thing.
  let n = int(calc.round(calc.abs(ms) * 100))
  let sign = if agree { "" } else if ms > 0 { "+" } else { "\u{2212}" }
  let label = sign + "0." + (if n < 10 { "0" + str(n) } else { str(n) }) + " ms"
  map-frame(
    rings: 3,
    bias: 56.0 * ms,
    fix-at: if agree { me } else { none },
    readout: tag(colour: if agree { fix } else { t.ink }, "your clock: " + label),
  )
}

#side-by-side(
  split: (auto, 1fr),
  gutter: 24pt,
  flipbook(clock-frame, frames: 26, fps: 12, width: map-w * 1pt, height: map-h * 1pt,
           still: clock-frame(0.25)),
  [
    Your phone's clock is off by about a millisecond.

    #block(above: 1.1em, below: 1.1em, text(size: 1.25em, fill: fix, weight: "bold")[
      1 ms × #emph[c] ≈ 300 km
    ])

    All three rings grow or shrink together, and *no point* lies on all of them.
  ],
)

== Three unknowns

#speaker-note[
  This slide is only here so the next one can happen. Read the tuple aloud and
  move on.
]

// Source of the morph. The three coordinates are pinned so that each flies to
// its own place on the next slide instead of to whichever letter happens to be
// nearest. The tuple grows a fourth entry, so everything after `x` shifts.
#statement(color: fix, size: 2.5em, above: 0pt)[
  #morph(<unknowns>, $ (#pin(<x>, $x$), #pin(<y>, $y$), #pin(<z>, $z$)) $)
]

// The equation flies too, and it is the more important of the two: the claim
// is that the next slide shows the *same* equation, not a new one.
#align(center, text(size: 1.2em, morph(<ranges>, inline: false, $
  sqrt((x - x_i)^2 + (y - y_i)^2 + (z - z_i)^2) = c dot.op Delta t_i
$)))

#v(0.7em)

// `at: 2`, not `auto`. A morph does not consume a step. It has to stand from
// the moment the slide is entered, or there would be nothing for the previous
// slide to fly to, so `auto` here would resolve to step 1 and the box would
// arrive together with the formula it comments on.
#anim(callout(title: [Three satellites, three equations])[
  Solved, as long as the travel time #box($Delta t_i$) is the truth.
], at: 2)

== Four unknowns

#speaker-note[
  The turn of the talk. Let the flight finish before the sentence: the point is
  that only one thing changed, and it is not the geometry. A phone that has
  solved for b is holding atomic time as a by-product.
]

// Target of the morph. `b` has no pin and no counterpart, so it simply appears
// where the others come to rest, which is exactly the reading we want: the
// tuple did not change, it grew.
#statement(color: fix, size: 2.5em, above: 0pt)[
  #morph(<unknowns>, $ (#pin(<x>, $x$), #pin(<y>, $y$), #pin(<z>, $z$), b) $)
]

#align(center, text(size: 1.2em, morph(<ranges>, inline: false, $
  sqrt((x - x_i)^2 + (y - y_i)^2 + (z - z_i)^2) = c dot.op (Delta t_i - b)
$)))

#v(0.7em)

// A step of its own, after the flight has landed: the whole point is that only
// the unknowns changed, and a sentence appearing mid-flight would compete with
// the one thing worth watching.
#anim(
  callout(title: [What the fourth satellite is for])[
    It solves for #box($b$), the error of your own clock.
  ],
  at: 2,
  enter: "rise",
)


= The clocks in orbit

== Two effects, opposite signs

#speaker-note[
  Twenty thousand kilometres up the field is weaker, and a clock there runs
  fast. The satellite also circles at 3.9 km/s, and a moving clock runs slow.
  They do not cancel: gravity wins by a factor of six.
]

// Bars to scale, nine points to the microsecond, on one common zero line. Two
// numbers in two boxes would have to be compared by reading; here the second
// bar is plainly the shorter one, and the third is what is left.
#let clock-row(name, why, value, colour, width: 9pt) = box(width: 778pt, height: 74pt, {
  let zero = 330pt
  place(horizon, stack(spacing: 9pt,
    text(size: 25pt, weight: "bold", fill: colour, name),
    text(size: 19pt, fill: t.muted, why)))
  let long = calc.abs(value) * width
  let from = if value < 0 { zero - long } else { zero }
  place(horizon, dx: from, rect(width: long, height: 50pt, fill: colour, stroke: none))
  // The number stands inside a bar that has room for it, beside a short one.
  let number = text(size: 30pt, weight: "bold", {
    if value < 0 { sym.minus } else { "+" }
    str(calc.abs(value)) + " µs"
  })
  if long > 200pt {
    place(horizon, dx: from, box(width: long, inset: (right: 16pt),
      align(right, text(fill: white, number))))
  } else { place(horizon, dx: zero + 14pt, text(fill: colour, number)) }
  place(dx: zero, line(length: 100%, angle: 90deg, stroke: 2pt + t.ink))
})

#stack(
  anim(clock-row([Gravity], [weaker up there: runs fast], 45, faster.darken(12%)), at: 1),
  anim(clock-row([Speed], [3.9 km/s: runs slow], -7, slower), at: 2),
  anim(clock-row([Together], [per day], 38, fix), at: 3),
)

#v(0.4em)

#anim(at: 4)[
  A satellite's clock gains *38 millionths of a second* on yours, every day.
]

== The correction is a factory setting

#speaker-note[
  The relativity correction for the orbit is not code that runs somewhere. It
  was tuned into the oscillator before launch.
]

#statement(size: 2.2em, color: fix, above: 0pt, below: 0.2em)[
  *38 µs × #emph[c] ≈ 11 km*
]

#anim(align(center)[Every day, if nobody did anything about it.])

#v(0.8em)

// `stride: 0`: the two numbers are one comparison and arrive together.
#tiles(
  stride: 0,
  columns: 2,
  card(title: [Built to run at])[
    #text(size: 1.18em, weight: "bold")[10.229 999 995 43 MHz]
  ],
  card(title: [Heard on the ground at], color: faster)[
    #text(size: 1.18em, weight: "bold")[10.23 MHz]
  ],
)

#anim[The correction is set before launch, in the clock itself.]

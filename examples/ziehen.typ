// "Closing the Door": a talk on damping.
//
//   typst compile ziehen.typ ziehen.html --format html --features html
//   typst compile ziehen.typ ziehen.pdf
//
// This deck does not switch its picture, it pulls it. The step response of a
// damped oscillator hangs on a single number, and that is precisely the case
// `scene` exists for: the deck writes the function from the number to the
// picture and says at which values the talk stops.
//
// One drawing function carries almost all of it: the scene on ζ, the scene on
// a pair of spring and oil, and the flipbook, which gets the same curve with a
// runner on it. Only the root locus is its own drawing, and it is the second
// view of the same number.

#import "@preview/cetz:0.5.2"
#import "@preview/typstage:0.7.0": *

#let t = themes.default

#show: presentation.with(
  theme: t,
  title: [Closing the Door],
  subtitle: [One number decides whether it slams, sticks, or settles],
  author: [A talk on damping],
  date: [26 August 2026],
  // A deck whose content is continuously in motion cannot afford a slide
  // change that moves as well: the eye should not have to work out which of
  // "the picture is being pulled" and "the slide turned" it just saw.
  transition: "fade",
  transition-duration: 380,
  duration: 460,
  style: it => { set par(justify: false); it },
)

// ── Colours that mean something ────────────────────────────────────────────
// Fixed once here and handed in everywhere, so that a meaning changes its
// colour in one place rather than seven.

#let pulled = t.accent                    // the curve that is being pulled
#let rest = t.strong.transparentize(35%)  // the position everything runs to
#let guide = t.border.darken(22%)         // axes and construction lines
#let quiet = t.muted                      // labelling

// Everything written into a drawing has one of these two sizes. A slide is
// 842 pt wide, and below about 16 pt nobody in the back row reads it.
#let small = 16pt
#let large = 22pt

// The three scenes and the flipbook share one measure: as wide as the column
// beside them allows, as tall as the slide has room.
#let WIDE = 490pt
#let TALL = 296pt

// ── The drawing ────────────────────────────────────────────────────────────
//
// The step response of a spring-mass-damper: where is the door at time `tt` if
// it is let go at zero? Two quantities settle it, the natural frequency `w`
// and the damping ratio `z` -- and the scenes of this deck differ only in
// which of the two they pull.

#let SECONDS = 12.0    // seconds on show
#let SX = 0.67      // one second in canvas units
#let SY = 2.45      // the height at which the door is shut

// The rectangle that holds the canvas open. Without it the canvas would grow
// with its content, and pulling would move the whole picture instead of the
// curve -- the manual has the case under "A drawing that moves". Whatever
// reaches past it is clipped: an overshoot running off the top would open the
// canvas up exactly as a missing frame would.
#let FRAME = ((-1.05, -1.42), (8.75, 4.62))
#let CLIP-TOP = 4.05
#let CLIP-BOTTOM = -0.45

/// Where the door is at time `tt`, as a fraction of the way from open to shut.
///
/// Three cases, and the middle one is not a nicety: at `z = 1` the two roots
/// fall together, and the underdamped formula would divide by zero there. A
/// scene travels continuously through that place, so the neighbourhood of 1
/// needs the separate branch, not merely the point itself.
#let door-at(w, z, tt) = {
  let a = w * tt
  if calc.abs(z - 1.0) < 0.004 {
    1.0 - (1.0 + a) * calc.exp(-a)
  } else if z < 1.0 {
    let d = calc.sqrt(1.0 - z * z)
    1.0 - calc.exp(-z * a) * (calc.cos(d * a * 1rad) + z / d * calc.sin(d * a * 1rad))
  } else {
    let r = calc.sqrt(z * z - 1.0)
    let (s1, s2) = (-z + r, -z - r)
    1.0 - (s2 * calc.exp(s1 * a) - s1 * calc.exp(s2 * a)) / (s2 - s1)
  }
}

/// Two decimal places, always. `calc.round` drops the trailing zero, and a
/// readout that switches between "1" and "0.15" twitches while it is pulled,
/// at precisely the spot the room is looking at.
#let two-places(x) = {
  let n = calc.round(x, digits: 2)
  let whole = calc.floor(calc.abs(n))
  let frac = calc.round((calc.abs(n) - whole) * 100)
  str(whole) + "." + (if frac < 10 { "0" } else { "" }) + str(frac)
}

/// The point of the curve at time `tt`, already clipped.
#let point-at(w, z, tt) = (
  tt * SX,
  calc.max(CLIP-BOTTOM, calc.min(CLIP-TOP, door-at(w, z, tt) * SY)),
)

// 60 sample points. Fewer, and the overshoot at small ζ gets a corner instead
// of a peak; more costs something in every single frame of a scene.
#let SAMPLES = 60

/// The step response, drawn. `runner` puts a dot on the curve -- the one
/// place in this deck where the clock decides instead of the key.
#let response(w, z, note: none, runner: none) = cetz.canvas(length: 50pt, {
  import cetz.draw: *

  rect(..FRAME, stroke: rgb(0, 0, 0, 0))

  line((0, CLIP-BOTTOM), (0, CLIP-TOP), stroke: 1.2pt + guide)
  line((0, 0), (8.5, 0), stroke: 1.2pt + guide)
  line((0, SY), (8.5, SY), stroke: (paint: rest, thickness: 1.4pt, dash: "dashed"))
  content((-0.26, SY), text(size: small, fill: t.strong)[shut], anchor: "east")
  content((-0.26, 0), text(size: small, fill: quiet)[open], anchor: "east")
  content((SECONDS * SX, -0.14), text(size: small, fill: quiet)[12 s], anchor: "north-east")

  line(..range(SAMPLES + 1).map(i => point-at(w, z, SECONDS * i / SAMPLES)),
       stroke: 3pt + pulled)

  if runner != none {
    let p = point-at(w, z, runner)
    line((p.at(0), 0), p, stroke: (paint: pulled.transparentize(70%), thickness: 2pt))
    circle(p, radius: 0.18, fill: pulled, stroke: none)
  }

  // The scale ζ stands on. It is what the scene is really reporting: the
  // thing travelling here is the value the key pulls.
  let dial(x) = (0.55 + x / 2.0 * 4.0, -0.86)
  line(dial(0.0), dial(2.0), stroke: 1.6pt + guide)
  for m in (0, 1, 2) {
    line((dial(m).at(0), -0.98), (dial(m).at(0), -0.74), stroke: 1.6pt + guide)
    content((dial(m).at(0), -1.08), text(size: small, fill: quiet)[#m],
            anchor: "north")
  }
  content((0.3, -0.86), text(size: large, fill: pulled)[$zeta$], anchor: "east")
  circle(dial(calc.min(2.0, z)), radius: 0.17, fill: pulled, stroke: none)

  // The readout, in a box of fixed width so that one digit more shifts
  // nothing. Inside the frame that is cosmetic; at the edge it would be the
  // difference between standing still and travelling. Wide enough for the
  // longest of them -- the pair of spring and oil needs about 300 pt, and a box
  // that made it wrap would break the line between "ζ =" and its value.
  content((8.5, 4.6), box(width: 360pt, align(right, text(size: large, fill: quiet, {
    if note != none [#note #h(0.8em)]
    text(fill: pulled)[$zeta = #two-places(z)$]
  }))), anchor: "north-east")
})

/// The same number, second view: the two roots of $s^2 + 2 zeta s + 1$.
///
/// They are the reason something *happens* at ζ = 1 rather than merely
/// continuing, which is why they get a scene of their own and not a formula.
// The scale follows from the furthest stop: at ζ = 2 the far root sits at
// −3.73, and it should stand in the picture rather than cling to its edge.
// The unit falls out of that, and the frame out of the unit -- not the other
// way round.
//
// The far root keeps about a tenth of the width from the edge: any closer, and
// the dot reads as about to fall off the slide.
#let UNIT = 1.91   // one unit of the complex plane
#let ROOT-FRAME = ((-8.05, -2.67), (0.8, 2.67))

#let root-locus(z) = cetz.canvas(length: 55.36pt, {
  import cetz.draw: *

  rect(..ROOT-FRAME, stroke: rgb(0, 0, 0, 0))

  line((-7.6, 0), (0.7, 0), stroke: 1.2pt + guide)
  line((0, -2.5), (0, 2.5), stroke: 1.2pt + guide)
  content((0.7, -0.1), text(size: small, fill: quiet)[Re], anchor: "north-east")
  content((0.12, 2.6), text(size: small, fill: quiet)[Im], anchor: "north-west")
  for m in (1, 2, 3) {
    line((-m * UNIT, -0.12), (-m * UNIT, 0.12), stroke: 1.2pt + guide)
    // The one at −1 stands beside its tick: the circle runs through there.
    content((-m * UNIT + if m == 1 { -0.1 } else { 0 }, -0.2),
            text(size: small, fill: quiet)[$-#m$],
            anchor: if m == 1 { "north-east" } else { "north" })
  }

  // The circle the pair travels on for as long as it is a pair: its radius is
  // the natural frequency, and the screw only turns the angle. Which is why
  // ζ = 1 is the end of it -- there is nothing further round the circle.
  // Written as a polyline rather than as `arc`: which of the two halves cetz
  // makes of a pair of angles has to be looked up; from points it can be read.
  line(..range(41).map(i => {
    let a = (90deg + i * 4.5deg)
    (UNIT * calc.cos(a), UNIT * calc.sin(a))
  }), stroke: (paint: rest, thickness: 1.4pt, dash: "dashed"))

  let poles = if z < 1.0 {
    let d = calc.sqrt(1.0 - z * z)
    ((-z * UNIT, d * UNIT), (-z * UNIT, -d * UNIT))
  } else {
    let r = calc.sqrt(z * z - 1.0)
    // Clipped like the curve next door: a root running out of the frame would
    // open the canvas up and set the whole picture travelling. The bound sits
    // clear of the furthest stop -- at ζ = 2 the far root wants -7.13, and a
    // bound that caught it would move the one number this scale was built for.
    ((calc.max(-7.4, (-z + r) * UNIT), 0.0), (calc.max(-7.4, (-z - r) * UNIT), 0.0))
  }
  for pk in poles {
    line((pk.at(0), 0), pk,
         stroke: (paint: pulled.transparentize(70%), thickness: 2pt))
    circle(pk, radius: 0.17, fill: pulled, stroke: none)
  }

  content((-7.6, 2.6), box(width: 140pt,
    text(size: large, fill: pulled)[$zeta = #two-places(z)$]), anchor: "north-west")
})

/// The mechanism itself, once and motionless: spring, oil, mass.
#let mechanism = cetz.canvas(length: 92pt, {
  import cetz.draw: *

  line((0, -0.9), (0, 1.5), stroke: 2pt + guide)
  for i in range(6) {
    line((0, -0.85 + i * 0.45), (-0.2, -0.65 + i * 0.45), stroke: 1.2pt + guide)
  }

  // The spring: it is what shuts the door, and it is the reason there is
  // anything to oscillate with in the first place.
  let zigzag = range(13).map(i => (
    0.35 + i * 0.19,
    0.9 + (if calc.rem(i, 2) == 0 { 0.0 } else if calc.rem(i, 4) == 1 { 0.24 } else { -0.24 }),
  ))
  line((0, 0.9), ..zigzag, (3.0, 0.9), stroke: 2.2pt + t.strong)
  content((1.5, 1.24), text(size: large, fill: t.strong)[spring $k$], anchor: "south")

  // The oil: it shuts nothing at all. It only decides how fast.
  line((0, -0.3), (1.1, -0.3), stroke: 2.2pt + pulled)
  rect((1.1, -0.68), (2.0, 0.08), stroke: 2.2pt + pulled,
       fill: pulled.transparentize(88%))
  line((1.55, -0.3), (3.0, -0.3), stroke: 2.2pt + pulled)
  line((1.55, -0.58), (1.55, -0.02), stroke: 5pt + pulled)
  content((1.55, -0.8), text(size: large, fill: pulled)[oil $c$], anchor: "north")

  rect((3.0, -0.75), (3.95, 1.35), fill: t.surface, stroke: 2pt + guide)
  content((3.475, 0.3), align(center, text(size: large)[door \ $m$]))
})

/// A small still of the same curve, for a card. The frame is as wide as the
/// card and stops where the door does.
#let still(z, height: 88pt) = cetz.canvas(length: 1pt, {
  import cetz.draw: *
  let (w, shut) = (290, height / 1pt * 0.62)
  line((0, 0), (0, height / 1pt), stroke: 1.2pt + guide)
  line((0, 0), (w, 0), stroke: 1.2pt + guide)
  line((0, shut), (w, shut), stroke: (paint: rest, thickness: 1.4pt, dash: "dashed"))
  content((-6, shut), text(size: small)[shut], anchor: "east")
  content((-6, 3), text(size: small, fill: quiet)[open], anchor: "east")
  line(..range(91).map(i => (i / 90 * w, shut * door-at(1.0, z, SECONDS * i / 90))),
       stroke: 3pt + pulled)
})

// The right-hand column of a scene slide stands in a box of fixed height: the
// layers arrive one after another and then stay, and without a fixed measure
// the whole column would shift at every stop.
#let beside(body) = box(width: 100%, height: TALL, align(horizon, body))

/// One line as it belongs to a stop: the value in front, the sentence behind.
/// Four of them have to fit in the box together, because a layer stays until
/// the end of the slide -- which is why the sentences are short.
#let stop-line(marke, body) = block(spacing: 0.75em, {
  set par(leading: 0.5em)
  text(fill: pulled, weight: "bold", marke)
  h(0.5em)
  body
})

// ═══════════════════════════════════════════════════════════════════════════

= A door is a decision

== Two doors, both wrong

#speaker-note[
  Everybody in the room has met both of these this week. Wait for the nodding
  before you go on; the rest of the talk is easier once they have supplied the
  examples themselves.
]

#v(1fr)

#side-by-side(
  split: (1fr, 1fr),
  align: top,
  equal: true,
  card(title: [The one that slams])[
    #align(center, still(0.15))
    The whole corridor hears it.
  ],
  card(title: [The one that sticks])[
    #align(center, still(2.0))
    The latch never catches.
  ],
)

#v(0.6em)

#anim(at: 2, enter: "fade-up", callout(title: [The chair is the tell])[
  Both get propped open with one. Same spring, same door: the two failures are
  one adjustment apart.
])

#v(1fr)

== The same spring, a different valve

#speaker-note[
  If there is a closer on the door of this room, point at it. The screw is
  usually on the end of the barrel and it is usually painted over.
]

#v(1fr)

#side-by-side(
  split: (390pt, 1fr),
  gutter: 32pt,
  align: horizon,
  mechanism,
  [
    The spring shuts the door. The oil shuts nothing: it only resists being
    moved quickly, and there is a screw on it.

    #anim(at: 2, enter: "fade-up")[
      That screw changes *one number*, and the number is the entire difference
      between the two doors.
    ]
  ],
)

#v(1fr)

= Turning the knob

== Watch it settle

#speaker-note[
  Do not read the four lines out. Pull the scene one stop at a time and let
  the curve say it; the lines are there so the room can look back.
]

#v(0.5em)

// The heart of the deck. The stops are the values themselves -- 0.15 to 2 --
// and not a fraction of a running time: that is the whole difference from a
// flipbook, and the reason the key pulls here rather than the clock.
#side-by-side(
  split: (WIDE, 1fr),
  gutter: 22pt,
  align: top,
  scene(
    "settle",
    z => response(1.0, z),
    stops: (0.15, 0.4, 1.0, 2.0),
    tween: 6,
    width: WIDE,
    height: TALL,
  ),
  beside[
    #scene-layer("settle", 1)[
      #stop-line[0.15][Barely any oil. It swings past the frame again and again.]
    ]
    #scene-layer("settle", 2)[
      #stop-line[0.40][A quarter of the way past, once.]
    ]
    #scene-layer("settle", 3)[
      #stop-line[1.00][The first setting with no overshoot at all.]
    ]
    #scene-layer("settle", 4)[
      #stop-line[2.00][Thick oil. It never quite arrives.]
    ]
  ],
)

== The number has a name

#v(1fr)

The screw sets no time and no speed. It sets a ratio.

#statement(size: 2.6em, color: t.accent, above: 0.35em, below: 0.35em)[
  $ zeta = c / (2 sqrt(k m)) $
]

#align(center)[
  $c$ the oil #h(1.6em) $k$ the spring #h(1.6em) $m$ what has to be moved
]

#anim(at: 2, enter: "fade-up")[
  A ratio has no units. So the same number describes a door, a car on a bad road
  and the arm of a camera crane.
]

#v(1fr)

== Where the boundary is

#speaker-note[
  This is the only algebra in the talk. It exists to make the next slide
  inevitable rather than pretty.
]

#v(1fr)

Write the motion down, and the question collapses into one square root:

#statement(size: 1.7em, color: t.strong, above: 0.2em, below: 0.4em)[
  $ s = omega (-zeta plus.minus sqrt(zeta^2 - 1)) $
]

// Three cases beside one another: which side of one is the whole question, and
// a row of cards reads as a number line where three paragraphs do not.
#tiles(
  at: 2,
  columns: (1fr, 1fr, 1fr),
  card(title: $zeta < 1$)[*A complex pair.* The door comes back.],
  card(title: $zeta = 1$)[*One root, twice.* Nothing left to swing with.],
  card(title: $zeta > 1$)[*Two real roots.* The slower one is in charge.],
)

#v(1fr)

== The roots go for a walk

#speaker-note[
  Same screw as two slides ago, second view. Say that out loud — otherwise
  half the room takes this for a new topic.
]

#v(0.5em)

// The same quantity, a different picture -- and three of the four stops are
// literally the numbers from two slides ago. That is what `stops` naming the
// values rather than 0 to 1 buys: 0.4 means here what it meant there, and the
// source says so without the two scenes having to be laid side by side.
#side-by-side(
  split: (WIDE, 1fr),
  gutter: 22pt,
  align: top,
  scene(
    "roots",
    z => root-locus(z),
    stops: (0.0, 0.4, 1.0, 2.0),
    tween: 6,
    width: WIDE,
    height: TALL,
  ),
  beside[
    #scene-layer("roots", 1)[
      #stop-line[0.00][Nothing decays. The door swings for ever.]
    ]
    #scene-layer("roots", 2)[
      #stop-line[0.40][Down a circle of fixed radius: the swing dies out.]
    ]
    #scene-layer("roots", 3)[
      #stop-line[1.00][They meet on the real axis, exactly once.]
    ]
    #scene-layer("roots", 4)[
      #stop-line[2.00][They part. The one near zero sets the pace.]
    ]
  ],
)

= What the knob costs

== Critical never quite arrives

#speaker-note[
  The word "critical" does the damage. People hear it as "best", and it only
  ever meant "the boundary". Point back at the ζ = 1 curve if anyone doubts
  that it never touches the line.
]

#v(1fr)

// The three settings the argument is about, in one picture and enlarged around
// the line they are all trying to reach.
#let overshoots = cetz.canvas(length: 1pt, {
  import cetz.draw: *
  let (w, shut) = (400, 138)
  line((0, 0), (0, 200), stroke: 1.2pt + guide)
  line((0, 0), (w, 0), stroke: 1.2pt + guide)
  line((0, shut), (w, shut), stroke: (paint: rest, thickness: 1.4pt, dash: "dashed"))
  content((-6, shut), text(size: small)[shut], anchor: "east")
  content((-6, 3), text(size: small, fill: quiet)[open], anchor: "east")
  let curve(z, ..stroke) = line(
    ..range(101).map(i => (i / 100 * w, shut * door-at(1.0, z, 9 * i / 100))),
    stroke: (paint: pulled, thickness: 3pt) + stroke.named())
  curve(0.4)
  curve(0.7, paint: quiet)
  curve(1.0, paint: t.strong)
  content((196, 182), text(size: 18pt, fill: pulled)[$zeta = 0.4$: 25% past], anchor: "west")
  content((272, 157), text(size: 18pt, fill: quiet)[$zeta = 0.7$: 5% past], anchor: "west")
  content((158, 92), text(size: 18pt, fill: t.strong)[$zeta = 1$: never touches], anchor: "west")
})

#side-by-side(
  split: (452pt, 1fr),
  gutter: 28pt,
  align: horizon,
  overshoots,
  [
    At $zeta = 1$ the overshoot is gone. That is all it promises.

    Whatever arrives in finite time overshoots.
  ],
)

#v(0.6em)

#anim(at: 2, enter: "fade-up", callout(title: [Which is why doors are set under one])[
  A door has to latch, so it has to arrive, so it has to overshoot.
])

#v(1fr)

== Two knobs, one number

#speaker-note[
  The middle stop is the one that surprises people: nobody touched the oil,
  and the damping changed anyway.
]

#v(0.5em)

// A stop may be a tuple, and here it is one: spring and oil travel together.
// That is the honest shape of the claim -- ζ is not a third adjustment beside
// the two, it is the thing both of them move.
#side-by-side(
  split: (WIDE, 1fr),
  gutter: 22pt,
  align: top,
  scene(
    "both",
    (k, c) => response(calc.sqrt(k), c / (2 * calc.sqrt(k)),
                      note: text(fill: t.strong)[
                        $k = #two-places(k)$ #h(0.7em) $c = #two-places(c)$
                      ]),
    stops: ((1.0, 1.0), (4.0, 1.0), (4.0, 2.0)),
    tween: 6,
    width: WIDE,
    height: TALL,
  ),
  beside[
    #scene-layer("both", 1)[
      #stop-line[$k = 1, c = 1$][As sold: #box($zeta = 0.5$).]
    ]
    #scene-layer("both", 2)[
      #stop-line[$k = 4, c = 1$][Twice as quick, and half the damping on the same oil.]
    ]
    #scene-layer("both", 3)[
      #stop-line[$k = 4, c = 2$][$zeta$ is back at $0.5$, and the door shuts in half the time.]
    ]
    #v(0.5em)
    #scene-layer("both", 3, enter: "fade-up")[
      #text(fill: quiet)[Two adjustments, one number.]
    ]
  ],
)

= Away from the drawing

== The door itself

#speaker-note[
  Step three starts it. Say the last sentence while it runs — it loops, so
  there is no hurry.
]

#v(0.5em)

#side-by-side(
  split: (WIDE, 1fr),
  gutter: 22pt,
  align: top,
  // The flipbook, for contrast, and with a late `at:`: the clock starts when
  // it is visible, not when its slide arrives. On the first two steps it lies
  // still on frame 0 and begins at zero the moment it is uncovered.
  flipbook(
    u => response(1.0, 0.4, runner: u * SECONDS),
    frames: 24,
    fps: 20,
    at: "3-",
    width: WIDE,
    height: TALL,
  ),
  beside(stagger(
    start: 1,
    spacing: 0.9em,
    [So far time was an axis, and it held still.],
    [In a scene the value is yours. The drawing waits for the key.],
    [This one does not wait: twenty-four frames on the browser's own clock.],
  )),
)

== What to set it to

#v(1fr)

// Three settings, each with the number in front, because the number is what the
// talk was about.
#let setting(number, body) = grid(
  columns: (118pt, 1fr),
  align: (left + horizon, left + horizon),
  text(size: 1.7em, weight: "bold", fill: pulled, number),
  body,
)

#stagger(
  start: 2,
  spacing: 0.9em,
  setting($approx 0.3$)[*A car suspension.* One that never overshoots feels dead.],
  setting($approx 1$)[*A camera crane.* A picture that swings back cannot be used.],
  setting($< 1$)[*A door.* It has to reach the latch.],
)

#v(0.6em)

#callout(title: [The whole talk])[
  Too far below one and it argues. At one and above it dawdles. The screw is
  worth a quarter turn and ninety seconds of your afternoon.
]

#v(1fr)

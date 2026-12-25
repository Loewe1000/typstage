// themes.stage: a big hall and a weak projector.
//
// "How Far Is the Moon?": the most familiar distance in the sky, and hardly
// anybody has it right. A talk to be read from the last row, so every slide
// says one thing, in large type or in a drawing as wide as the stage.
//
//   typst compile theme-stage.typ theme-stage.html --format html --features html
//   typst compile theme-stage.typ theme-stage.pdf

#import "@preview/typstage:0.7.0": *

// A theme is a dictionary, so its colours are available to our own drawings.
#let t = themes.stage

// Two meaning colours, used by every drawing: the Earth is the theme's own
// blue, the Moon a grey that a weak projector still shows. Whatever is under
// discussion right now is orange.
#let earth = t.strong
#let moon = rgb("#6d7682")
#let now = rgb("#c4460c")

#show: presentation.with(
  theme: t,
  title: [How Far Is the Moon?],
  subtitle: [One number, and a picture to keep],
  author: [Public Lecture · Main Hall],
  date: [9 October 2026],
  // In a hall the slide change is seen from the side as well. A cross-fade is
  // the quietest one there is.
  transition: "fade",
)

// ───────────────────────────────────────────────────────────────────────────
//  Drawings
// ───────────────────────────────────────────────────────────────────────────

// A disc by its centre. Every drawing below is built from it.
#let disc(x, y, d, colour, body: none) = place(dx: x - d / 2, dy: y - d / 2, circle(
  radius: d / 2, fill: colour, inset: 0pt, stroke: none,
  align(center + horizon, body)))

// Words centred on a point, for a drawing whose parts have fixed places.
#let words(x, y, size: 26pt, colour: t.ink, body) = place(dx: x - 200pt, dy: y,
  block(width: 400pt, align(center, text(size: size, weight: "bold", fill: colour, body))))

// The one scale of this talk, true in size *and* in distance: 384 400 km are
// 30.2 diameters of the Earth (12 742 km), and the Moon (3 475 km) is a little
// more than a quarter as wide. At 24 pt for the Earth the whole of it just
// fills the stage.
#let e = 24pt
#let m = e * 3475 / 12742
#let far = e * 384400 / 12742
#let left-edge = 20pt

// ═══════════════════════════════════════════════════════════════════════════

= The picture in your head

== Where would you put the Moon?

#speaker-note[
  Let the hall vote by raising hands: A, B or C. Most people take A or B. Do not
  say who is right. The answer comes two slides on.
]

// Three places on one line, in true scale. The letters are large, the Moons are
// as small as they really are beside such an Earth.
#box(width: 778pt, height: 214pt, {
  let y = 72pt
  disc(left-edge, y, e, earth)
  place(dx: 0pt, dy: 116pt, text(size: 26pt, weight: "bold", fill: earth)[Earth])
  for (name, n) in (("A", 5), ("B", 12), ("C", 30.17)) {
    let x = left-edge + n * e
    disc(x, y, m, moon)
    place(dx: x - 2pt, dy: y + 14pt, rect(width: 4pt, height: 26pt, fill: now, stroke: none))
    disc(x, y + 72pt, 64pt, now, body: text(size: 38pt, weight: "bold", fill: white,
      top-edge: "bounds", bottom-edge: "bounds", name))
  }
})

#anim(callout(kind: "question", title: [Hands up: A, B or C?])[
  The sizes and the distances are to one scale.
])

== Every drawing cheats

#speaker-note[
  Schoolbooks have no choice: at true distance both would be dots. The sizes in
  this picture are right, only the gap is wrong. Thirty times this Earth is nine
  and a half times the width of the slide.
]

#box(width: 778pt, height: 268pt, {
  disc(150pt, 134pt, 268pt, earth, body: text(size: 34pt, weight: "bold", fill: white)[Earth])
  disc(420pt, 134pt, 268pt * 3475 / 12742, moon)
  words(420pt, 184pt, colour: moon)[Moon]
  place(dx: 516pt, dy: 38pt, block(width: 262pt, {
    text(size: 34pt, weight: "bold")[The sizes are right.]
    v(8pt)
    anim(at: 2, text(size: 34pt, weight: "bold", fill: now)[The gap is wrong.])
  }))
})

#anim(at: 3)[At this size the Moon belongs *almost ten slides* to the right.]

== Thirty Earths
#invert

#speaker-note[
  So C was right. Count along with the hall if you like: the row fills in five
  goes of six.
]

// The answer on the dark side of the theme. The row fills in five goes: a
// number like thirty is only believed once it has been seen piling up. The first
// disc is the Earth itself and stays filled; the Moon stands where C stood.
#let light = themes.night
#box(width: 778pt, height: 128pt, {
  let y = 72pt
  disc(left-edge, y, e, light.accent)
  for go in range(5) {
    let discs = range(1, 30).filter(i => calc.quo(i, 6) == go)
    place(anim(at: go + 2, enter: "fade", box(width: 778pt, height: 128pt,
      for i in discs {
        place(dx: left-edge + i * e - e / 2 + 1.5pt, dy: y - e / 2 + 1.5pt,
          circle(radius: e / 2 - 1.5pt, fill: light.surface, stroke: 2pt + light.accent))
      })))
  }
  disc(left-edge + far, y, m, white)
})

#anim(at: 7, text(size: 1.9em, weight: "bold")[Thirty Earths reach the Moon.])

= How we know

== A flash of light and a stopwatch

#speaker-note[
  Astronauts of Apollo 11, 14 and 15 left mirrors on the Moon. Observatories
  still send laser flashes there. The time varies with the orbit; 2.56 seconds
  belong to the mean distance.
]

#box(width: 778pt, height: 190pt, {
  disc(70pt, 82pt, 140pt, earth)
  disc(738pt, 82pt, 140pt * 3475 / 12742, moon)
  let arrow(y, from, to) = {
    let way = if to > from { 1 } else { -1 }
    place(line(start: (from, y), end: (to - way * 16pt, y), stroke: 7pt + now))
    place(polygon(fill: now, stroke: none,
      (to, y), (to - way * 28pt, y - 16pt), (to - way * 28pt, y + 16pt)))
  }
  // `place` around every `anim`: on its own each would take up a line of the box.
  let layer(at, body) = place(anim(at: at, enter: "fade", box(width: 778pt, height: 190pt, body)))
  words(70pt, 68pt, colour: white)[Earth]
  words(738pt, 140pt, colour: moon)[Moon]
  layer(2, arrow(46pt, 164pt, 700pt))
  layer(3, {
    arrow(118pt, 700pt, 164pt)
    words(432pt, 64pt, size: 32pt, colour: now)[2.56 seconds]
  })
})

#anim(at: 4, callout(title: [Half the time, times the speed of light])[
  #text(size: 1.15em)[1.28 s × 300 000 km/s = *384 000 km*]
])

== How long would you travel?

#speaker-note[
  Without a break, and on a road that does not exist. The light needs a little
  more than a second one way. Apollo 11 went into orbit around the Moon three
  days after its launch.
]

// `table.header` gives the theme its dark head row; the last line is the one
// that sums up the slide before.
#table(
  columns: (1fr, auto, auto),
  align: (left, right, right),
  table.header([], [speed], [time]),
  [On foot], [5 km/h], [*9 years*],
  [By car], [100 km/h], [*160 days*],
  [By airliner], [900 km/h], [*18 days*],
  [Apollo 11], [by rocket], [*3 days*],
  [Light], [300 000 km/s], [*1.3 seconds*],
)

== It is leaving

#speaker-note[
  Measured with the same mirrors. The tides are the reason: they brake the
  Earth and push the Moon outwards.
]

#v(1fr)

#align(center, stack(spacing: 44pt,
  text(size: 5.4em, weight: "bold", fill: now,
       top-edge: "cap-height", bottom-edge: "baseline")[\+3.8 cm],
  text(size: 1.3em)[every year, about as fast as a fingernail grows],
))

#v(1.4fr)

== The Moon in this hall

#speaker-note[
  Bring both balls and walk the distance. A football is 22 centimetres wide, so
  the Moon has 6 and stands 6.6 metres away.
]

#box(width: 778pt, height: 196pt, {
  // The two balls in true proportion to one another; the gap is not, and the
  // figure on the arrow says so.
  let d = 176pt
  disc(d / 2, d / 2 + 8pt, d, earth, body: text(size: 27pt, weight: "bold", fill: white)[football])
  disc(730pt, d / 2 + 8pt, d * 3475 / 12742, moon)
  words(690pt, 138pt, colour: moon)[tennis ball]
  place(line(start: (206pt, 96pt), end: (676pt, 96pt), stroke: 6pt + now))
  for x in (206pt, 676pt) {
    place(line(start: (x, 78pt), end: (x, 114pt), stroke: 6pt + now))
  }
  words(441pt, 40pt, size: 40pt, colour: now)[6.6 metres]
})

#anim(callout(kind: "memo", title: [Keep this picture])[
  A football, a tennis ball, and seven big steps in between.
])

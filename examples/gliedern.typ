// A deck that draws its own table of contents, and knows where it stands.
//
//   typst compile gliedern.typ gliedern.html --format html --features html
//   typst compile gliedern.typ gliedern.pdf
//
// A long talk needs a slide the room can come back to. This deck builds that
// slide from the deck itself instead of a hand-kept list: `deck-outline()`
// says how the thing is cut -- one entry per section, with the slides beneath
// it -- and `info().section` says which one is running. Nothing is written
// twice, so nothing can drift.
//
// Two things follow from that, and both are the point:
//
//   * Rename a section and the contents slide renames itself.
//   * Move a slide from one part to another and the counts follow.
//
// `first`, `last` and `count` are transitive: a depth-1 section counts the
// slides of its sub-sections too.

#import "@preview/typstage:0.7.0": *

#let t = themes.editorial
#let hier = t.accent
#let leise = t.muted

// The contents slide, built once and shown four times. It asks the deck where
// it stands rather than being told, so the same call serves as the opening
// overview and as the divider between parts -- and no number is kept by hand,
// the slide counts on the right included.
#let wegweiser() = context {
  let teile = deck-outline().filter(a => a.depth == 1)
  let jetzt = info().section.number
  let zeile(a, da) = {
    let ton = if da { hier } else { leise }
    let satz(b) = text(size: 1.3em, fill: ton, weight: if da { "bold" } else { "regular" }, b)
    (satz[#a.number], satz(a.title),
     text(fill: ton)[#a.count #if a.count == 1 [slide] else [slides]])
  }
  grid(
    columns: (auto, 1fr, auto),
    column-gutter: 0pt,
    inset: (x: 14pt, y: 21pt),
    align: (left + bottom, left + bottom, right + bottom),
    // The line on the left closes the hairline a browser leaves between two
    // filled cells.
    stroke: (x, y) => (bottom: 0.7pt + t.border)
      + if x > 0 and y + 1 == jetzt { (left: 0.8pt + hier.lighten(90%)) },
    fill: (_, y) => if y + 1 == jetzt { hier.lighten(90%) },
    ..teile.map(a => zeile(a, a.number == jetzt)).flatten()
  )
}

// ═══════════════════════════════════════════════════════════════════════════
//  The drawings
// ═══════════════════════════════════════════════════════════════════════════
//
// Computed, not traced: the lines of latitude and longitude are where the
// projection puts them.

#let gitter = t.muted
#let zug(punkte, ..strich) = curve(..strich, curve.move(punkte.first()),
  ..punkte.slice(1).map(p => curve.line(p)))

// The globe, seen from 25 degrees north. A point on the far side is `none`, and
// the line is cut there.
#let kugel(r) = {
  let punkt(l, b) = {
    let nord = 25deg
    let tief = calc.sin(nord) * calc.sin(b) + calc.cos(nord) * calc.cos(b) * calc.cos(l)
    if tief >= 0 {
      (r + r * calc.cos(b) * calc.sin(l),
       r - r * (calc.cos(nord) * calc.sin(b) - calc.sin(nord) * calc.cos(b) * calc.cos(l)))
    }
  }
  let linie(punkte) = {
    let stueck = ()
    for q in punkte + (none,) {
      if q != none { stueck.push(q) } else {
        if stueck.len() > 1 { place(top + left, zug(stueck, stroke: 1.2pt + gitter)) }
        stueck = ()
      }
    }
  }
  box(width: 2 * r, height: 2 * r, {
    place(circle(radius: r, fill: hier.lighten(88%), stroke: 2pt + hier))
    for l in range(-180, 180, step: 30) { linie(range(-90, 91, step: 3).map(b => punkt(l * 1deg, b * 1deg))) }
    for b in range(-60, 61, step: 30) { linie(range(-180, 181, step: 3).map(l => punkt(l * 1deg, b * 1deg))) }
  })
}

// A flat grid, every field the same size.
#let blatt(b, h) = box(width: b, height: h, fill: hier.lighten(88%), stroke: 2pt + hier, {
  for i in range(1, 8) { place(top + left, dx: b * i / 8, line(angle: 90deg, length: h, stroke: 1.2pt + gitter)) }
  for i in range(1, 6) { place(top + left, dy: h * i / 6, line(length: b, stroke: 1.2pt + gitter)) }
})

// Mercator's grid from the equator to 75 degrees north. The height of a parallel
// is ln(tan(45 + b/2)), which is what makes the fields taller toward the pole. Width and height go
// together: nine fields of 30 degrees, or the angles would be wrong.
#let mercator(breite) = {
  let rand = 44pt
  let feld = breite - rand
  let hoehe = feld * calc.ln(calc.tan(82.5deg)) / (270deg / 1rad)
  let y(b) = hoehe * (1 - calc.ln(calc.tan(45deg + b * 1deg / 2)) / calc.ln(calc.tan(82.5deg)))
  box(width: breite, height: hoehe + 4pt, {
    place(dx: rand, rect(width: feld, height: hoehe, fill: hier.lighten(88%), stroke: none))
    for i in range(0, 10) {
      place(dx: rand + feld * i / 9, line(angle: 90deg, length: hoehe, stroke: 1.2pt + gitter))
    }
    for b in (0, 15, 30, 45, 60, 75) {
      place(dx: rand, dy: y(b), line(length: feld, stroke: 1.2pt + gitter))
      if calc.rem(b, 30) == 0 or b == 75 {
        place(dy: y(b) - 10pt, box(width: rand - 8pt, height: 20pt,
          align(right + horizon, text(size: 15pt, fill: gitter)[#b°])))
      }
    }
    place(dx: rand, zug(((feld / 9, y(8)), (feld * 8 / 9, y(70))), stroke: 5pt + hier))
    place(dx: rand + feld / 9 - 7pt, dy: y(8) - 7pt, circle(radius: 7pt, fill: hier, stroke: none))
    place(dx: rand + feld * 8 / 9 - 7pt, dy: y(70) - 7pt, circle(radius: 7pt, fill: hier, stroke: none))
  })
}

#show: presentation.with(
  theme: t,
  title: [What a Map Cannot Say],
  subtitle: [Four things a projection decides for you],
  author: [Geography \ Dr~Halloran],
  date: [19 March 2026],
  transition: "fade",
)

// ═══════════════════════════════════════════════════════════════════════════

= Where we are going

== Contents

#speaker-note[
  Read the four parts out once, slowly. They will see this slide three more
  times, and each time one line will be the loud one.
]

#title-above

#wegweiser()

// ═══════════════════════════════════════════════════════════════════════════

= Every map is a lie

== The claim

#speaker-note[
  The word "lie" is deliberate and they will push back on it. Let them.
]

#align(center, stack(dir: ltr, spacing: 26pt,
  kugel(92pt),
  box(height: 184pt, align(horizon, text(size: 2.6em, fill: hier)[→])),
  box(height: 184pt, align(horizon, blatt(250pt, 150pt))),
))

#v(0.4em)

#text(size: 1.35em)[A sphere does not fit on a rectangle.]

#anim(at: "2-")[
  Every flat map chose what to keep and what to lose.
]

== What can be kept

// One picture per property: the outline that stays itself, two fields of equal
// size, a course that meets every meridian at the same angle.
#let insel(g) = scale(g * 100%, reflow: true, polygon(fill: hier, stroke: none,
  ..((2, 20), (7, 9), (15, 11), (20, 3), (31, 0), (34, 8), (43, 10), (49, 19), (44, 25), (47, 33),
     (36, 36), (29, 30), (21, 37), (13, 33), (12, 26)).map(((x, y)) => (x * 1pt, y * 1pt))))
#let bild(b) = box(width: 170pt, height: 76pt, align(center + horizon, b))
#let kurs = box(width: 134pt, height: 74pt, {
  for i in range(4) { place(dx: 17pt + i * 33.3pt, line(angle: 90deg, length: 74pt, stroke: 1.4pt + gitter)) }
  place(line(start: (0pt, 72pt), end: (134pt, 2pt), stroke: 4pt + hier))
})
#let eigenschaft(b, wort, satz) = grid(
  columns: (170pt, 1fr), column-gutter: 26pt, align: horizon,
  bild(b), [#text(size: 1.2em, weight: 700, wort) \ #satz],
)
#stagger(dim: true, spacing: 9pt,
  eigenschaft(stack(dir: ltr, spacing: 16pt, align(horizon, insel(0.95)), insel(1.8)),
    [Shape], [A small island looks like itself.]),
  eigenschaft(stack(dir: ltr, spacing: 18pt,
      rect(width: 42pt, height: 74pt, fill: hier, stroke: none),
      align(horizon, rect(width: 74pt, height: 42pt, fill: hier, stroke: none))),
    [Area], [Equal areas stay equal on paper.]),
  eigenschaft(kurs, [Direction], [A steady course is a straight line.]),
)

#anim(at: "4-", text(size: 1.35em, weight: 700, fill: hier)[Never all three at once.])

== Where we are

#speaker-note[
  The divider. It is the same slide as the contents, and the running part is
  the loud line -- nobody has to be told which one it is.
]

#title-above

#wegweiser()

// ═══════════════════════════════════════════════════════════════════════════

= Mercator, and why it will not go away

== Straight lines at sea

#speaker-note[
  This is the part they half know from the internet. The interesting bit is
  not that Greenland is wrong, it is *why* the wrongness was worth it.
]

#layout(platz => mercator(platz.width))

#v(0.3em)

#text(size: 1.2em)[Hold one compass bearing: a straight line.]

#anim(at: "2-")[
  That was worth any distortion at the poles.
]

== The price

#title-above

// Squares, so the eye compares areas and nothing else. The sides follow the
// true areas, 30.4 and 2.17 million square kilometres.
#let land(seite, name, ton) = box(width: seite, height: seite, fill: ton, align(center + horizon,
  text(size: 16pt, weight: 700, fill: white, name)))
#let gross = 142pt
#let klein = gross * calc.sqrt(2.17 / 30.4)
#let feld(wort, ..teile) = grid(
  columns: 1, row-gutter: 12pt,
  text(weight: 700, size: 1.1em, wort),
  stack(dir: ltr, spacing: 14pt, ..teile),
)
#grid(
  columns: (1fr, 1fr), column-gutter: 30pt,
  feld([On the map], land(gross, [Africa], gitter), land(gross, [Greenland], hier)),
  feld([On the globe], land(gross, [Africa], gitter),
    box(height: gross, align(bottom, stack(dir: ltr, spacing: 10pt,
      land(klein, none, hier),
      box(height: klein, align(horizon, text(weight: 700, fill: hier)[Greenland])))))),
)

#v(0.5em)

#stagger[
  - Greenland looks as big as Africa. It is fourteen times smaller.
  - Toward the poles the distortion grows without limit.
  - The poles themselves are not on the map at all.
]

== Where we are

#title-above

#wegweiser()

// ═══════════════════════════════════════════════════════════════════════════

= What to ask of a map

== Three questions

#speaker-note[
  They should leave with these three, not with a list of projections.
]

// Each question with the answer this hour gave for Mercator's map.
#let frage(nr, satz, antwort) = block(width: 100%, stroke: (bottom: 0.7pt + t.border),
  inset: (bottom: 16pt), grid(
    columns: (40pt, 1fr), row-gutter: 13pt,
    text(size: 1.5em, fill: hier, weight: 700)[#nr], text(size: 1.5em, satz),
    [], [Mercator: #antwort]))
#stagger(dim: true, spacing: 18pt,
  frage(1)[What was this map *for*?][steering a ship],
  frage(2)[What did it *give up* for that?][true areas],
  frage(3)[*Who* drew it, and when?][Gerard Mercator, in 1569],
)

== Where we are

#title-above

#wegweiser()

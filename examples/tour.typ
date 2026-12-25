// A Tour of typstage: the introduction deck.
//
// This is the one deck that is allowed to be about typstage itself, so it takes
// that literally: the slide about `morph` uses a morph to say what a morph is
// for, the slide about `stagger` unfolds, the slide about `bridge-job` drives a
// lamp in a foreign document. The movement is the argument.
//
//   typst compile tour.typ tour.html --format html --features html
//   typst compile tour.typ tour.pdf
//   typst compile tour.typ handout.pdf          (with handout: 3 below)
//
// The HTML fetches two files at run time, both relative to where it lies:
// `demo.mp4` beside it and `medien/airhorn.mp3` one folder down. Move the
// HTML without them and it loses the video and the horn; the runtime notes
// each missing file in its error list while the page loads, not when
// somebody presses the key.
//
// `themes.default` with `palettes.textbook`: a theme is a dictionary and a
// palette is colour on its own, so `+` is all it takes to put one on the
// other. Red for the built shapes, a blue accent, cream card surfaces. The
// deck reads its own colours back out of `t` wherever it draws by hand, so a
// change here reaches every drawing on it.
//
// The slide transitions used below are "zoom", "fade", "push" and "cover". The
// full set is none, fade, slide, push, cover, uncover, zoom, blur, iris, wipe,
// flip and cube; a typo in one of them stops the build and lists them all.
//
// A body is a box of fixed height, so a short slide would stick to the top with
// white space under it. `#v(1fr)` at both ends centres one; a pure `fr` spacer
// is passed through untouched even where it stands next to tracked elements.

#import "@preview/typstage:0.7.0": *

// Two meaning colours, declared once here and passed in wherever they are
// needed. This deck's theme keeps none of its own. `live` marks the parts of a
// slide that actually move, so even a still screenshot says which half of the
// slide is alive; `done` is its counterpart on the bridged lamp.
// `body-position` is the air under a title. The theme gives 48pt; here it is
// less, because most slides carry a drawing and centre it themselves.
#let t = themes.default + palettes.textbook + (body-position: 16pt)
#let live = t.accent
#let done = rgb("#3f7d3a")

// A listing in the size the last row needs. `size` is what the letters measure
// on the slide: `raw` sets them at 0.88 of the text around, so that is undone.
// Several lines stand on one field; the theme tints inline code line by line.
#let code(lang, body, size: 16pt) = {
  set par(leading: 0.6em)
  let satz = text(size: size / 0.88, raw(lang: lang, body))
  if not body.contains("\n") { return satz }
  show highlight: it => it.body
  block(fill: t.surface, inset: (x: 7pt, y: 8pt), satz)
}

#show: presentation.with(
  theme: t,
  title: [A Tour of typstage],
  subtitle: [Every function once, and what it is for],
  author: [typstage #runtime-version],
  date: [25 December 2026],
  // Start with less in the speaker view: next step, note, solution, class clock,
  // pen, media and values. "More -> View" brings the rest back during the talk.
  // `pen: (colors: (red, blue, ..))` beside `preset` would replace the four pen
  // colours; the sheet "Drawing" offers more during the talk.
  speaker-view: (preset: "lesson"),
  transition: "slide",
  // Both in milliseconds: the slide change, and the reveal of one element.
  transition-duration: 420,
  duration: 520,
  // The style hook reaches slides *and* the moving parts. A tracked element is
  // typeset a second time, in a frame of its own, and that frame never sees a
  // `#set` rule written in the document, so shared typography has to go here.
  style: it => {
    set par(justify: false)
    it
  },
  // What reaches the room, as against what only the speaker sees. Every entry
  // is at work in this deck, and the section "In the room" shows each one: the
  // clock reads in fives, `a` sounds the horn, the bell is what the video on
  // the slide about `ends-at` ends on, and the dot is a little larger than its
  // default for a hall where the back row sits far away.
  room: (
    clock: (step: 5),
    sounds: (a: "medien/airhorn.mp3"),
    bell: "08:15",
    pointer: (size: 3%),
  ),
  // The link back to the contents at the foot of every section slide, in this
  // deck's own words: the default word and the slide it leads to.
  section-back: back => [#back.word · slide #back.contents.number],
  // For the PDF of a lesson: with `--input typstage-annotations=7a.json` the
  // strokes and texts of that class are set into it. Without the input this
  // line does nothing. The slide "On paper" quotes the call.
  annotations: p => json(p),
)

== The route

// An agenda before the first section. Nothing is running yet, so
// `highlight: true` has nothing to mark and sets the list as it is -- it used
// to come out pale throughout, every entry dimmed as still to come. It is
// also where every link back at the foot of a section slide leads: to the
// nearest contents before that slide.
#speaker-note[
  Name the six stops and move on. The list is the deck's own structure, so it
  cannot fall out of step with the slides behind it.
]

#v(1fr)

#text(size: 30pt, contents(highlight: true))

#v(1fr)

= What this is

== One source, three outputs

#speaker-note[
  Don't go into the mechanics here. This slide says what comes out of the box;
  how it is made is the next one.
]

// One file on the left, three things it turns into on the right, drawn: a
// browser window, a pile of pages, a sheet with room to write.
#let grau(w, h: 7pt) = rect(width: w, height: h, fill: t.border, stroke: none)
#let blatt(w, h, body) = box(width: w, height: h, fill: white,
  stroke: 1.5pt + t.muted, body)
#let mini(w, h) = blatt(w, h, {
  place(dx: 8%, dy: 14%, rect(width: 46%, height: 10%, fill: live, stroke: none))
  for (i, b) in (70%, 58%, 64%).enumerate() {
    place(dx: 8%, dy: 38% + i * 16%, rect(width: b, height: 6%, fill: t.border, stroke: none))
  }
})
#let ausgabe(bild, was, wie) = align(center, {
  box(height: 150pt, align(center + horizon, bild))
  v(8pt, weak: true)
  strong(was)
  linebreak()
  text(size: 18pt, fill: t.muted, wie)
})

#v(1fr)

#grid(columns: (236pt, 44pt, 1fr, 1fr, 1fr), column-gutter: 6pt, align: center + horizon,
  align(start, blatt(236pt, 200pt, pad(16pt, code("typ",
    "= A section\n== A slide\nOne point.\n#pause\nAnd another.", size: 18pt)))),
  curve(stroke: 4pt + live, curve.move((0pt, 0pt)), curve.line((30pt, 0pt)),
        curve.move((18pt, -11pt)), curve.line((31pt, 0pt)), curve.line((18pt, 11pt))),
  ausgabe(box(width: 156pt, height: 110pt, {
    place(rect(width: 100%, height: 100%, fill: t.surface, stroke: 1.5pt + t.muted, radius: 5pt))
    for i in range(3) { place(dx: 8pt + i * 11pt, dy: 6pt, circle(radius: 3pt, fill: t.muted, stroke: none)) }
    place(dx: 10pt, dy: 20pt, mini(136pt, 78pt))
    place(dx: 112pt, dy: 66pt, polygon(fill: live, stroke: none, (0pt, 0pt), (20pt, 11pt), (0pt, 22pt)))
  }), [A talk], [HTML, it moves]),
  ausgabe(box(width: 150pt, height: 110pt, {
    for i in (2, 1, 0) { place(dx: i * 12pt, dy: 20pt - i * 10pt, mini(126pt, 78pt)) }
  }), [Slides], [PDF, a page each]),
  ausgabe(blatt(104pt, 146pt, {
    for i in range(3) {
      place(dx: 8pt, dy: 10pt + i * 45pt, mini(50pt, 32pt))
      for k in range(3) { place(dx: 64pt, dy: 16pt + i * 45pt + k * 10pt, line(length: 32pt, stroke: 1pt + t.muted)) }
    }
  }), [A handout], [PDF, `handout: 3`]),
)

#v(1fr)

#anim([The HTML carries every slide. Only videos and web embeds load from outside.],
      at: 2, enter: "fade-up")

#v(1fr)

== Typst sets, the browser moves

#let satz = $a^2 + b^2 = c^2$
#let feld-breite = 372pt
#let buehne(body) = box(width: feld-breite, height: 150pt, fill: t.surface, body)

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  align(center)[
    // The place of the formula, to the point: that is what Typst decides.
    #buehne({
      let s = text(size: 44pt, top-edge: "bounds", bottom-edge: "bounds", satz)
      place(center + horizon, context {
        let m = measure(s)
        box(width: m.width, height: m.height, {
          s
          for y in (-13pt, m.height) { place(top + left, dy: y, dx: -30pt, line(length: m.width + 60pt, stroke: 1pt + t.muted)) }
          for x in (0pt, m.width) { place(top + left, dx: x, dy: -30pt, line(length: m.height + 60pt, angle: 90deg, stroke: 1pt + t.muted)) }
        })
      })
    })

    *Typst* places every sign and writes the slide as SVG.
  ],
  anim(align(center)[
    #buehne({
      for (i, anteil) in (84%, 66%).enumerate() {
        place(left + horizon, dx: 16pt + i * 56pt, dy: 42pt - i * 38pt,
              text(size: 44pt, fill: live.transparentize(anteil), satz))
      }
      place(left + horizon, dx: 128pt, dy: -36pt, text(size: 44pt, fill: live, satz))
    })

    The *browser* moves it, and only what asked for it.
  ], at: "2-", enter: "fade-up"),
)

#anim(callout(title: [So shared typography goes into `style:`])[
  A moving piece is set in a frame of its own. That frame does not see the
  document's `#set` rules.
], at: "3-", enter: "fade-up")

#v(1fr)

== Two ways to write a deck

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [As headings])[
    #code("typ",
      "#show: presentation.with(\n  title: [My talk])\n\n= A section\n== A slide\nOne point.\n#pause\nAnd another.")

    For talks written by hand.
  ],
  card(title: [As arguments])[
    #code("typ",
      "#presentation(\n  title-slide(title: [My talk]),\n  section([A section]),\n  slide(title: [A slide],\n        note: [Say this],\n        [One point.]),\n)\n")

    For talks a script puts together.
  ],
)

#anim([Stay with one of the two. This deck is written in headings.], at: 2, enter: "fade-up")

#v(1fr)

= Revealing

== anim: one piece, one step

// The zoom is the loudest transition in the set, and it is used exactly once:
// here, where the talk stops describing the deck and starts describing the
// steps inside a slide.
#transition("zoom")

// Every row is said twice: the strip in the middle draws on which steps the
// piece is there, and the tile on the right *is* that piece. The last one
// stands on step 1, goes away on step 2 and comes back on step 3.
#let takt(..da) = grid(columns: (46pt,) * 3, column-gutter: 6pt,
  ..range(1, 4).map(n => box(width: 46pt, height: 46pt,
    fill: if n in da.pos() { live } else { none },
    stroke: 1.5pt + if n in da.pos() { live } else { t.border },
    align(center + horizon, text(weight: 700, top-edge: "cap-height", bottom-edge: "baseline",
      fill: if n in da.pos() { white } else { t.muted }, str(n))))))
#let stueck(body) = box(width: 260pt, height: 58pt, fill: t.surface, stroke: 1.5pt + live,
  align(center + horizon, strong(body)))

#v(1fr)

#grid(columns: (1fr, auto, 260pt), column-gutter: 34pt, row-gutter: 18pt,
  align: start + horizon,
  text(fill: t.muted)[What you write], text(fill: t.muted)[The steps], text(fill: t.muted)[The piece],
  code("typ", "anim[..]", size: 24pt), takt(2, 3), anim(stueck[The next free step], at: auto),
  code("typ", "anim(at: 3)[..]", size: 24pt), takt(3), anim(stueck[From step 3 on], at: 3),
  code("typ", "anim(at: \"1,3\")[..]", size: 24pt), takt(1, 3),
  anim(stueck[Here, gone, here again], at: "1,3", enter: "fade-left"),
)

#v(1fr)

Without `at:` the pieces number themselves, also after you insert one.

#v(1fr)

== stagger: several things, one after another

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), gutter: 40pt, align: horizon,
  {
    code("typ", "#stagger[\n  - ..\n  - ..\n]", size: 18pt)
    v(12pt)
    stagger[
      - Write a list.
      - Every point is one step.
      - The bullets wait for their points.
    ]
  },
  {
    // `stride: 0` puts all five on one step; `stagger:` is the delay between
    // two of them. The bars stand below each other, because a stagger sets
    // its pieces as a column.
    code("typ", "#stagger(stride: 0, stagger: 90,\n  bar, bar, bar, bar, bar)", size: 18pt)
    v(12pt)
    stagger(stride: 0, stagger: 90, spacing: 9pt,
      ..(330pt, 280pt, 230pt, 180pt, 130pt).map(b =>
        block(width: b, height: 24pt, fill: live)))
    v(10pt)
    [One keypress, a wave of any pieces.]
  },
)

#v(1fr)

== build: a drawing that cannot be taken apart

// A CeTZ canvas or a lilaq diagram is one piece. Typst hands out the finished
// setting, and what was a line in it cannot be reached from outside any more,
// so there is no `anim` around a part of a drawing. What there is, is the
// drawing itself, as often as one wants it.
//
// `draw` is called once per step and handed a question. `from(k, value)` gives
// the value back once the k-th piece is due and otherwise the same thing made
// of air: a colour with alpha 0, a stroke with a transparent brush, a text in
// `hide`. The piece is therefore never really missing, every stage measures the
// same to the point, and nothing around it moves while the drawing grows.
#v(1fr)

#side-by-side(
  split: (1.35fr, 1fr), gutter: 34pt, align: horizon,
  build(from => {
    let w = 420pt
    let h = 280pt
    let a = (30pt, h - 34pt)
    let b = (w - 34pt, h - 34pt)
    let c = (w - 34pt, 20pt)
    let name(x, y, body, ..stil) = place(dx: x, dy: y, text(size: 30pt, ..stil, body))
    box(width: w, height: h, {
      place(line(start: a, end: b, stroke: 5pt + t.muted))
      name(w / 2 - 10pt, h - 30pt, $a$)
      place(line(start: b, end: c, stroke: from(2, 5pt + t.muted)))
      place(dx: w - 58pt, dy: h - 58pt, rect(width: 24pt, height: 24pt, stroke: from(2, 2pt + t.muted)))
      place(dx: w - 24pt, dy: h / 2 - 24pt, from(2, text(size: 30pt, $b$)))
      place(line(start: a, end: c, stroke: from(3, 6pt + live)))
      place(dx: w / 2 - 34pt, dy: h / 2 - 62pt, from(3, text(size: 34pt, fill: live, $c$)))
    })
  }, steps: 3, start: 1),
  stagger[
    - `steps: 3` asks the drawing three times what is due.
    - Only one stage is drawn at a time, so no line is printed twice.
  ],
)

#v(1fr)

== cue: in whatever order the room calls it out

// `stagger` has an order and holds to it. This group has none. The digits 1 to
// 9 pick the point that was just named, and the speaker view shows which digit
// belongs to which. The group owns as many steps as it has points either way,
// so the progress bar, the handout and the overflow check never learn that the
// order was open.
#speaker-note[
  Ask first, then press the digit. Whatever nobody names still arrives by
  pressing the right arrow, one unrevealed point at a time. On this slide the digits belong to the group. On
  a slide with gaps they reveal those, and everywhere else they start the
  class clock.
]

// f(x) = 1.5 sin x + 0.9 between 0.5 and 5.9. In that window it crosses zero
// twice, turns twice and is steepest at pi.
#let graph = (w: 420pt, h: 250pt)
#let gx(x) = (x - 0.2) / 5.9 * graph.w
#let gy(y) = graph.h * (1 - (y + 1.1) / 3.9)
#let gf(x) = 1.5 * calc.sin(x) + 0.9
#let marke-bei(x) = place(dx: gx(x) - 9pt, dy: gy(gf(x)) - 9pt,
  circle(radius: 9pt, fill: live, stroke: 2pt + white))
#let tangente(x, m, r) = place(line(start: (gx(x - r), gy(gf(x) - m * r)),
  end: (gx(x + r), gy(gf(x) + m * r)), stroke: 4pt + live))

#v(1fr)

// The group has to stand before its layers in the source, because a layer
// looks up which step its point was given. Each layer rides along with its own
// point, wherever the room puts it.
#side-by-side(
  split: (1fr, 420pt), gutter: 30pt, align: horizon,
  text(size: 26pt, cue("reading")[
    - Where it crosses zero.
    - Where it turns.
    - Where it is steepest.
  ]),
  box(width: graph.w, height: graph.h, {
    place(line(start: (0pt, gy(0)), end: (graph.w, gy(0)), stroke: 2pt + t.muted))
    let punkte = range(0, 91).map(i => { let x = 0.5 + i * 0.06; (gx(x), gy(gf(x))) })
    place(curve(stroke: 4pt + t.ink, curve.move(punkte.first()), ..punkte.slice(1).map(curve.line)))
    let ebene(n, body) = place(top + left, cue-layer("reading", n,
      box(width: graph.w, height: graph.h, body)))
    ebene(1, { marke-bei(3.785); marke-bei(5.640) })
    ebene(2, { for x in (calc.pi / 2, 3 * calc.pi / 2) { tangente(x, 0, 0.6); marke-bei(x) } })
    ebene(3, { tangente(calc.pi, -1.5, 0.75); marke-bei(calc.pi) })
  }),
)

#v(1fr)

A digit shows the point just named, `cue-layer` marks it in the drawing.

#v(1fr)

== pause: for slides that simply unfold

#v(1fr)

#text(size: 26pt)[Everything after a `#pause` arrives one step later. You have just
crossed the first.]

#pause

#callout(kind: "warning", title: [Where it does not reach])[
  Inside a grid cell, a table or a card, `#pause` is not seen. Take `anim` there.
]

#pause

#text(size: 26pt)[Two markers, three steps, and not a number anywhere.]

#v(1fr)

== alternatives: one place, changing content

// Three versions in the same box, each replacing the one before. The box is as
// large as the largest of them, so nothing around it jumps, which is the whole
// reason to reach for this instead of three separate `anim`s.
#let geteilt(n, bruch) = align(center, {
  let w = 620pt
  box(width: w, height: 120pt, {
    for i in range(n) {
      place(dx: i * w / n, rect(width: w / n, height: 120pt, stroke: 2.5pt + t.ink,
        fill: if i < n / 2 { live } else { t.surface }))
    }
  })
  v(6pt)
  block(text(size: 34pt, bruch))
})

#v(1fr)

// `start: 1`, so the slide does not open empty.
#align(center, alternatives(start: 1,
  geteilt(2, $1/2$),
  geteilt(4, $1/2 = 2/4$),
  geteilt(8, $1/2 = 2/4 = 4/8$),
))

#v(1fr)

#anim([Three versions in one place. Paper shows the last.], at: 3, enter: "fade-up")

#v(0.5fr)

= Moving

== morph: the same thing, in a new place

#speaker-note[
  Actually page forward here. A still frame shows nothing at all of what this
  slide is about.
]

#v(1fr)

#statement(size: 2.4em, color: live)[
  #morph(<identity>, $ e^(i pi) + 1 = 0 $)
]

#v(0.5fr)

#anim([On the next slide it stands again. It does not appear there anew, it
       *flies* across and grows on the way.],
      at: "2-", enter: "fade-up")

#anim([The two have to sit on *adjacent* slides. Longer chains are built link by
       link.], at: "3-", enter: "fade-up")

#v(1fr)

==

// A morph and a moving stage would fight each other, so the runtime cross-fades
// wherever a morph meets a slide change, whatever the transition says. The
// "fade" here only makes that explicit for whoever reads the source.
#transition("fade")

#v(1fr)

#align(center, morph(<identity>, text(size: 5em, fill: live)[$ e^(i pi) + 1 = 0 $]))

#v(1fr)

#anim(align(center, block(width: 76%)[
    While it flies, the slides cross-fade, whatever transition they ask for.
  ]), at: "2-", enter: "fade")

#v(0.5fr)

== pin: when the shape is not enough

#transition("push")

#v(1fr)

#statement(size: 2.6em)[
  #morph(<sum>, $ #pin("a", $a$) + #pin("b", $b$) = c $)
]

#v(0.5fr)

Glyphs find each other by shape, and then by distance. Where the wrong two would
meet, give the piece a name: `pin("a", $a$)`.

#anim([On the next slide the two named letters swap sides.], at: "2-", enter: "fade-up")

#v(1fr)

==

#transition("cover")

#v(1fr)

#align(center, morph(<sum>, text(size: 4em)[$ c = #pin("b", $b$) + #pin("a", $a$) $]))

#v(1fr)

#anim(align(center)[
    Without the names both letters would have stayed where they were.
  ], at: "2-", enter: "fade")

// What a name is worth beyond the pairing, and the one number behind it. A
// formula of more than 120 glyphs moves as one block -- per glyph it would
// read as a swarm, and every glyph costs two ghosts -- but the named pieces
// travel even there. The listing is quoted and not set: this deck's longest
// formula has 48 glyphs, so the number would have nothing to do here.
#anim(align(center)[
  Above 120 glyphs a formula moves as one block. Raise the limit with \
  #box(code("typ", "presentation.with(morph: (glyph-limit: 400))", size: 18pt))
], at: "3-", enter: "fade")

#v(0.5fr)

== morph: without leaving the slide

// The flight is not tied to a slide boundary. It happens between two steps,
// and two steps of one slide are as much two steps as the change to the next
// one. Two shapes carry that themselves, and both are on this slide at once,
// stepping together.
//
// Left, `stagger(morph: true)`: every piece stays from its own step on, so at
// a step change the piece set last is the source and the new one the target.
// The new line grows out of the line above while the line above stays put.
//
// Right, `alternatives(morph: true)`: the versions all stand in the same
// place, so the flight is no distance at all and what is left of it is the
// glyphs rearranging themselves where they stand.
//
// `start: 1` on the right so the two run side by side on the same three
// steps; left to itself it would take the three steps after them.
#speaker-note[
  Page forward and stay. Left the chain grows downwards, right the same three
  steps happen in one place. Nothing else on the slide moves.
]

// Kein `#v(1fr)`-Paar: fünf Gleichungszeilen füllen den Rumpf, und gepolstert
// lief die Folie unten hinaus.
#v(0.2fr)

// A caption over each half, because the two are told apart by which one they
// are and not by what they say. Set here rather than left to the reader: a
// slide that shows two things at once has to name both.
#let ueber(was, satz) = align(center, {
  text(size: 20pt, raw(was))
  linebreak()
  text(size: 18pt, fill: t.muted, satz)
  v(14pt)
})

// The chain, as pairs of left-hand and right-hand side. Written apart for one
// reason: `&` aligns inside *one* equation, and every piece of a stagger is an
// equation of its own. So the alignment comes out of a shared measurement
// instead -- the widest left-hand side, measured once, and every line set to
// exactly that width, flush right. The equals signs then stand in a column and
// every line is still its own piece for the flight to come out of.
// Vier benannte Zeichen statt zweier gleichnamiger. Gleiche Namen auf der
// Zielseite teilen sich *eine* Quelle -- das ist die Spaltung, die beim
// Ausmultiplizieren gewollt ist. Aber `a` und `a` in derselben Fassung sind
// zwei verschiedene Stellen der Rechnung, und ohne eigene Namen flog beim
// Schritt von `(a+b)(a+b)` auf `a(a+b) + b(a+b)` alles aus dem letzten `a`
// heraus, kreuz und quer. Die Ziffern stehen nirgends auf der Folie; sie sind
// nur die Namen.
#let eins = pin("a1", $a$)
#let zwei = pin("b1", $b$)
#let drei = pin("a2", $a$)
#let vier = pin("b2", $b$)

#let kette = (
  ($#pin("x", $x$)^2 + #pin("halb", $6$)#pin("x", $x$) + #pin("c", $2$)$, $0$),
  ($#pin("x", $x$)^2 + #pin("halb", $6$)#pin("x", $x$)$, $-#pin("c", $2$)$),
  ($#pin("x", $x$)^2 + #pin("halb", $6$)#pin("x", $x$) + 9$,
   $-#pin("c", $2$) + 9$),
  ($(#pin("x", $x$) + #pin("halb", $3$))^2$, $7$),
  ($#pin("x", $x$)$, $-#pin("halb", $3$) plus.minus sqrt(7)$),
)

// Measured and set in one size: the rule stands around the `context`.
#[#set text(size: 24pt)
#context {
  let breit = calc.max(..kette.map(z => measure(z.first()).width.pt())) * 1pt
  let zeile-roh(z) = box[
    #box(width: breit, align(right, z.first()))
    #h(0.3em) $=$ #h(0.3em)
    #z.last()
  ]
  // Feste Zeilenhöhe, und der Abstand zwischen den Blöcken ausdrücklich
  // gesetzt: nur so ist der Zeilenabstand eine Zahl, die auch die Anmerkungen
  // daneben benutzen können. (`spacing:` von `stagger` greift nur im
  // Listenzweig; hier stehen die Stücke einzeln, und dann zählt der
  // Blockabstand.)
  let zh = calc.max(..kette.map(z => measure(zeile-roh(z)).height.pt())) * 1pt
  let luft = 13pt
  let zeile(z) = box(height: zh, align(horizon, zeile-roh(z)))
  side-by-side(
    split: (1.35fr, 1fr), align: top,
    {
      ueber("stagger(morph: \"rewrite\")", [every line stays])
      // Ein Kasten mit fester Höhe, damit `place` an seiner oberen linken Ecke
      // hängt und nicht am Fluss: die Anmerkungen sollen *neben* den Zeilen
      // stehen, nicht unter ihnen.
      set block(spacing: luft)
      block(width: 100%, height: (zh + luft) * kette.len(), {
        stagger(morph: "rewrite", ..kette.map(zeile))
        // Was zu der jeweiligen Zeile geführt hat, an ihrem Rand.
        // `stagger-layer` schlägt den Schritt nach, statt ihn abzuzählen: die
        // Anmerkung zur Umformung k erscheint mit der Zeile, die aus ihr
        // hervorgeht -- und steht neben der Zeile *darüber*, denn dort wird
        // gerechnet. Daher `dy` eine Zeilenhöhe weniger.
        for (nr, was) in ((2, $| -2$), (3, $| +9$), (4, $"binomial"$),
                          (5, $| sqrt("")$)) {
          // `top + left` ausdrücklich: ohne eine Ausrichtung hängt `place` an
          // der Stelle im Fluss, an der es steht -- also unter der Kette --
          // und nicht an der Ecke des Kastens.
          place(top + left, dx: breit + 150pt,
                dy: (nr - 2) * (zh + luft) + zh / 2 - 8pt,
                stagger-layer("rewrite", nr,
                              text(size: 18pt, fill: t.muted, was)))
        }
      })
    },
    {
      ueber("alternatives(morph: true)", [one place])
      // Das `align(center, …)` gehört um den ganzen Aufruf: `alternatives`
      // baut einen Kasten so breit wie seine breiteste Fassung, und der stand
      // sonst linksbündig unter einer mittigen Überschrift.
      v(26pt)
      align(center, text(size: 25pt, alternatives(morph: true, start: 1, align: center + top,
        $ (#eins + #zwei)^2 $,
        $ (#eins + #zwei)(#drei + #vier) $,
        // Kein Zwischenschritt `a(a+b) + b(a+b)`. Dort wird *eine* Klammer zu
        // zweien, und was ein Zeichen mit sich nimmt, hängt daran, welche der
        // beiden Kopien man ansieht -- gemessen sah der Flug zerrissen aus,
        // gleich wie die vier Zeichen benannt waren. Der Schritt hier verteilt
        // jedes mit jedem, und dann hat jedes seinen Weg.
        $ #eins dot #drei + #eins dot #vier
          + #zwei dot #drei + #zwei dot #vier $,
        $ #eins#drei + #eins#vier + #zwei#drei + #zwei#vier $,
        $ #eins^2 + 2#eins#vier + #vier^2 $,
      )))
    },
  )
}]

#v(0.2fr)

== camera: closer, and back out again

// The camera aims at a `pin` and at nothing else -- the same named piece the
// magic move uses, so a slide that already names its parts adds nothing but
// the aim. No coordinates, no counting: a pin's marker is the rectangle the
// runtime measures anyway.
#v(1fr)

#statement(size: 2.2em)[
  $ nabla times bold(E) = - #pin(<detail>, $(partial bold(B)) / (partial t)$) $
]

#v(0.5fr)

#anim([One of Maxwell's four. The claim sits in the small term on the right: a
       magnetic field that *changes*.],
      at: "2-", enter: "fade-up")

// `at: "3"` in quotes is one step closed: in on three, out again on four.
// 110pt of margin, not the default 16: with a narrow margin the crop came out
// as a screenful of one fraction, with nothing around it to say where on the
// slide it sat. A bare `at: 3` would hold the crop to the end of the slide.
// Coming back out is a keypress like any other, so it is counted like one and
// shows up in `info().step.total`.
#camera(<detail>, at: "3", margin: 110pt)

#anim([`camera(<detail>, at: "3")` goes in for one step. Paper shows the slide
       whole.], at: "4-", enter: "fade-up")

#v(1fr)
== scene: a drawing that follows a number

// manim's `ValueTracker`, turned around. There a number moves while the film
// runs and the picture follows it; here Typst draws at compile time, so a
// number can only change at a step. The deck therefore writes a function from
// a value to a picture and says at which values the talk stops. Typst renders
// every stop and the frames between them; a keypress pulls the picture from
// one stop to the next.
//
// `stops` are the values themselves and not 0 to 1 -- that is the whole
// difference to `flipbook`, which knows only how far along it is.
#let tafel = (w: 430pt, h: 270pt)
#let tangent(x0) = {
  let (w, h) = tafel
  // The window on the plane: x from -2.2 to 2.2, y from -0.6 to 4.4.
  let px(x) = (x + 2.2) / 4.4 * w
  let py(y) = h - (y + 0.6) / 5.0 * h
  let f(x) = x * x
  let bogen = range(0, 89).map(i => {
    let x = -2.2 + i / 88 * 4.4
    (px(x), py(f(x)))
  })
  // The tangent at x0, from the derivative that this slide is about. Not
  // called `t`: that is the deck's own colour world, a few pages up.
  let tang(x) = f(x0) + 2 * x0 * (x - x0)
  box(width: w, height: h, clip: true, {
    place(rect(width: w, height: h, fill: t.surface, stroke: none))
    place(line(start: (0pt, py(0)), end: (w, py(0)),
               stroke: 1.5pt + t.muted))
    place(curve(stroke: 4pt + t.muted, curve.move(bogen.first()),
                ..bogen.slice(1).map(curve.line)))
    place(line(start: (px(-2.2), py(tang(-2.2))), end: (px(2.2), py(tang(2.2))),
               stroke: 4.5pt + live))
    place(dx: px(x0) - 8pt, dy: py(f(x0)) - 8pt,
          circle(radius: 8pt, fill: live, stroke: 2pt + white))
  })
}

#v(1fr)

#side-by-side(
  split: (tafel.w, 1fr), gutter: 30pt, align: horizon,
  // Three stops are two steps: the first is there as soon as the scene
  // appears, every further one costs a keypress. `tween` is the number of
  // frames *between* two stops, so this scene is 3 stops plus 2 times 8.
  scene("tangent", tangent, stops: (-1.7, 1.7, 0), tween: 8,
        width: tafel.w, height: tafel.h),
  [
    #code("typ", "#scene(\"tangent\",\n  x => .., tween: 8,\n  stops: (-1.7, 1.7, 0))", size: 18pt)

    #stagger[
      - Each stop is one keypress.
      - Typst draws the pictures in between as well.
    ]
  ],
)

// A layer belongs to one stop and shares its step. The scene has to stand
// before it in the source. It is the last stop, the one paper shows as well.
#scene-layer("tangent", 3,
  align(center, text(fill: live)[
    At the vertex the slope is zero.
  ]))

#v(1fr)

= Blocks and media

== The five layouts

// Every tile draws what it names, large enough to tell the five apart from the
// last row. `skizze` takes the picture as places on a box of fixed height.
#let hoehe = 66pt
#let skizze(..teile) = box(width: 100%, height: hoehe, teile.pos().join())
#let zeile(x, y, w, f: t.border, h: 7pt) = place(dx: x, dy: y, rect(width: w, height: h, fill: f, stroke: none))
#let rahmen(x, y, w, h, s) = place(dx: x, dy: y, rect(width: w, height: h, fill: white, stroke: s))

#v(1fr)

// `tiles` numbers its own reveals: one tile per step, without a hand-counted
// `at:` on each. The last two arrive together, as one `side-by-side`, which is
// why they are a separate `anim` and not two more tiles.
#tiles(
  columns: (1fr, 1fr, 1fr),
  card(number: 1, title: [card])[
    #skizze(rahmen(0%, 4pt, 100%, 62pt, 1.5pt + t.muted), zeile(0%, 4pt, 26%, f: live, h: 5pt),
      zeile(8%, 18pt, 40%, f: t.muted, h: 9pt), zeile(8%, 36pt, 80%), zeile(8%, 50pt, 66%))
    A named box.
  ],
  card(number: 2, title: [callout])[
    #skizze(rahmen(0%, 4pt, 100%, 62pt, 4pt + live),
      zeile(8%, 18pt, 40%, f: live, h: 9pt), zeile(8%, 36pt, 80%), zeile(8%, 50pt, 66%))
    What has to stick.
  ],
  card(number: 3, title: [side-by-side])[
    #skizze(rahmen(0%, 4pt, 58%, 62pt, 1.5pt + t.muted), rahmen(64%, 4pt, 36%, 62pt, 1.5pt + t.muted),
      zeile(6%, 18pt, 44%), zeile(6%, 34pt, 36%), zeile(70%, 18pt, 22%), zeile(70%, 34pt, 16%))
    Columns, `split:`
  ],
)

#anim(side-by-side(
  split: (1fr, 1fr), gutter: 14pt, align: top,
  card(number: 4, title: [statement])[
    #skizze(zeile(20%, 24pt, 60%, f: live, h: 20pt), zeile(34%, 54pt, 32%))
    One large line in the middle.
  ],
  card(number: 5, title: [tiles])[
    #skizze(..range(6).map(i => place(dx: calc.rem(i, 3) * 34.5%, dy: 4pt + calc.quo(i, 3) * 33pt,
      rect(width: 31%, height: 28pt, fill: if i < 4 { live.lighten(i * 20%) } else { none },
           stroke: 1.5pt + if i < 4 { live } else { t.border }))))
    A grid, one tile per step.
  ],
), at: "4-", enter: "rise", exit: "fade")

#v(1fr)

== callout: fifteen kinds of box

// `kind:` says what a box means. The theme gives the kind its colour, the
// package the symbol and a caption in the language of the deck; a title of
// one's own takes the place of the caption. All fifteen, in the package's own
// order; the body of each is what one writes.
#v(1fr)

#{
  set text(size: 16pt)
  grid(columns: (1fr, 1fr, 1.12fr, 1fr, 1fr), column-gutter: 8pt, row-gutter: 14pt,
    ..("info", "memo", "abstract", "conclusion", "goal", "notify", "tip", "idea", "success",
       "example", "question", "warning", "danger", "error", "experiment").map(k =>
      callout(kind: k, raw("\"" + k + "\""))))
}

#v(1fr)

`callout(kind: "warning")[..]` sets the colour, the symbol and the caption.

#v(1fr)

// The drawing function gets a name of its own so `still:` can call it a second
// time, for the single frame that goes into the PDF.
#let wellenfeld = (356pt, 200pt)
#let wave(anteil) = {
  // `anteil` runs from 0 to 1, and Typst renders every frame separately. Here
  // a curve grows from left to right, so the picture shows that it is being
  // *drawn* rather than merely moved. Not called `t`: that name belongs to the
  // deck's colour world at the top of this file.
  let (w, h) = wellenfeld
  let n = 60
  // `calc.round` returns a float; `range` wants an integer.
  let upto = calc.max(1, int(calc.round(n * anteil)))
  let points = range(upto + 1).map(i => (
    8pt + i / n * (w - 16pt),
    h / 2 - 70pt * calc.sin(i / n * 3 * calc.pi),
  ))
  box(width: w, height: h, clip: true, {
    place(rect(width: w, height: h, fill: t.surface, stroke: none))
    place(curve(
      stroke: 5pt + live,
      curve.move(points.first()),
      ..points.slice(1).map(p => curve.line(p)),
    ))
    place(dx: points.last().at(0) - 8pt, dy: points.last().at(1) - 8pt,
          circle(radius: 8pt, fill: live, stroke: none))
  })
}

== fit: for a block wider than the slide

// A wide table, a generated diagram, a list that came out of a data file:
// without `fit` such a block runs over the edge of the slide. In the PDF it is
// still to be seen standing there; in the browser the slide sits in a frame of
// fixed size and whatever reaches past it is simply cut away.
//
// Here the same table stands twice, each time in a frame as wide as the slide
// between its margins. Above it is cut where the slide would end, so months
// are missing; below `fit` has scaled it, and all twelve are there.
//
// `wrap: false` because this is a table. A paragraph or a list is offered the
// full width first and breaks into it instead of shrinking -- but anything
// that lays itself out in columns would rearrange its own columns, and that
// changes the picture rather than its size.
#let messreihe = table(
  columns: 13,
  stroke: 1pt + t.muted,
  inset: (x: 12pt, y: 9pt),
  align: center,
  table.header([], ..([Jan], [Feb], [Mar], [Apr], [May], [Jun], [Jul], [Aug], [Sep], [Oct],
    [Nov], [Dec]).map(strong)),
  [*Rain* / mm], ..(58, 42, 51, 37, 64, 71, 83, 69, 55, 62, 60, 66).map(v => [#v]),
)
#let fenster(farbe, body) = block(width: 100%, inset: (y: 8pt), clip: true,
  fill: t.surface, stroke: (right: 4pt + farbe), body)

#v(1fr)

*Without `fit`* the table ends at the edge of the slide. The last months are gone.

#fenster(rgb("#c62e3a"), box(width: 1100pt, messreihe))

#v(0.6fr)

#anim([
  *With `fit(wrap: false, ..)`* the same table is scaled until it goes in.

  #fenster(done, fit(wrap: false, height: 76pt, messreihe))
], at: 2, enter: "fade-up")

#v(0.6fr)

#anim([You give no factor, `fit` finds it. `grow: true` also makes a small block larger.],
  at: 3, enter: "fade-up")

#v(1fr)

== bleed: to the edge of the canvas

// `bleed` lays its body over the whole canvas: from the top left corner, as
// wide and as tall as the slide, whatever the margins and the title take. It
// lies right above the ground and under everything else -- the band with the
// title and the card further down are drawn on top of it -- and a slide that
// carries one draws no chrome: no number, no progress bar. It still counts.
//
// It stands first in the body, above any other content. A `place` inside it
// counts from the corner of the canvas; anchored at `bottom`, as below, from
// the lower edge. The photograph is one of the synthetic plates described in
// `mosaic-bilder/PROVENANCE.md`.
#bleed[
  #image("mosaic-bilder/street.webp", width: 100%, height: 100%, fit: "cover")
  #place(bottom + left, dx: 32pt, dy: -32pt, anim(at: 2, enter: "fade-up",
    block(width: 350pt, callout(title: [Things may appear on it])[
      An `anim` inside `bleed` works as anywhere else.
    ])))
]

#v(1fr)

#align(end, block(width: 350pt, align(start, card(title: [Edge to edge])[
  The picture takes the whole slide. The footer makes way.
])))

#v(1fr)

==

// A bare `==` is a slide without a title, and this is one. It draws no title
// band, and no running header either: under `themes.lesson`, whose header
// runs along the top, the slide number, the section and the hairline used to
// stay on such a slide, their height still reserved; now they go with the
// title. Footer and progress bar stay -- taking everything is what `bleed`
// next door is for.
//
// Empty means drawing nothing, not carrying no text: a title that is only a
// formula or a logo in a `box` is a title and draws its band.
#v(1fr)

#statement(size: 2.2em)[This slide has no title.]

#v(1fr)

#side-by-side(
  split: (1fr, 1.25fr), gutter: 30pt, align: horizon,
  code("typ",
      "==\nNo title at all.\n\n== $a^2 + b^2 = c^2$\nA formula is a title.", size: 18pt),
  stagger[
    - A bare `==` leaves the title out, and the body takes its height.
    - The footer stays. `bleed` takes that too.
  ],
)

#v(1fr)

== Video and flipbook

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), gutter: 30pt,
  // `poster` is what stands there while nothing is playing, and in the PDF,
  // where nothing can play at all. Without it that box would be empty on paper.
  // The size is exactly the clip's aspect ratio (1280×720): both the browser and
  // the PDF fill the box and crop for it, so any other ratio would cut something
  // off the sides.
  align(center)[
    #set block(spacing: 14pt)
    #video("demo.mp4", width: 355.6pt, height: 200pt, muted: true, loop: true,
          start: 0.5, end: 2.5,
          controls: false, radius: 6pt, poster: image("demo-poster.png"))
    *video* plays a file.
  ],
  align(center)[
    #set block(spacing: 14pt)
    #flipbook(
      wave,
      frames: 30, fps: 24, width: wellenfeld.first(), height: wellenfeld.last(), pingpong: true,
      // On paper there is no motion, so one frame has to do. `auto` would take
      // the first: here a dot at the left edge. `still` puts the finished curve
      // there instead.
      still: wave(1.0),
    )
    *flipbook* plays thirty drawings.
  ],
)

#v(1fr)

#anim([Typst sets each frame, so thirty frames are thirty pictures in the file.],
      at: "2-", enter: "fade-up")

#v(1fr)

== enter: "draw": the same curve, traced

// The flipbook next door drew this curve by setting thirty pictures. Here the
// same curve comes out of one. A stroked SVG path carries its own length;
// `stroke-dasharray` cuts it into a dash of exactly that length and a gap just
// as long, and `stroke-dashoffset` slides the dash in. At full offset nothing
// is there, at zero everything is, and in between a pen traces the path.
// Nothing is laid out twice.
//
// Deliberately the same wave as the flipbook: the room has just seen it built
// out of thirty layouts, and that is what makes this an argument rather than
// an example.
//
// Not on step one. Entering a slide restores the state instead of playing the
// entrances -- otherwise the transition and a dozen reveals would run against
// each other -- so a drawing needs a step in front of it.
//
// Two elements rather than one, laid over each other in a box of fixed size:
// every stroked path of *one* element sets off at the same time, and there is
// no knob for that. An order is said instead, one step per piece. That is the
// axis on step two and the curve on step three.
//
// 1400 ms, not the deck's 520: a drawing wants more time than a bullet point,
// and here the travel is the whole point.
#let feld = (440pt, 260pt)

#let grundlinie = {
  let (w, h) = feld
  line(start: (0pt, h / 2), end: (w, h / 2), stroke: 3pt + t.muted)
}

#let welle = {
  let (w, h) = feld
  let punkte = range(0, 121).map(i => (
    i / 120 * w,
    h / 2 - 100pt * calc.sin(i / 120 * 3 * calc.pi),
  ))
  curve(stroke: 6pt + live, curve.move(punkte.first()),
        ..punkte.slice(1).map(curve.line))
}

#v(1fr)

#side-by-side(
  split: (440pt, 1fr), gutter: 34pt, align: horizon,
  box(width: feld.first(), height: feld.last(), {
    place(anim(grundlinie, at: "2-", enter: "draw", duration: 900))
    place(anim(welle, at: "3-", enter: "draw", duration: 1400))
  }),
  stagger[
    - One picture instead of thirty.
    - Lines are traced, letters fade in.
    - A piece without a line says so in the console.
  ],
)

#v(1fr)

== textbox: write on the slide during the talk

What does the room say? Click into the box and type. *Bold*, _italic_, headings
and lists work as in Markdown.

// What could stand here goes along with the box and is seen in the speaker view
// only, behind the button "Solution".
#textbox("room", height: 1fr, size: 26pt, solution: [
  - Everybody has written one line before anybody speaks.
  - If nothing comes: "What would you try first?"
], default: ```md
## Ideas
- Click here
- **Type** along
```)
#v(14pt)

== ink-area: paper on the slide

Sketch $f(x) = (x - 1)^2 - 2$ on the left, work it out on the right.

// Named, so that a class finds its drawing again after this slide was edited.
#side-by-side(
  split: (1.4fr, 1fr), align: top,
  ink-area("parabola", grid: (x: (-4, 4), y: (-2, 3)), height: 236pt,
    solution: [Vertex $S(1|-2)$, zeros where $(x - 1)^2 = 2$.]),
  ink-area("working", grid: "squares", height: 236pt),
)

You draw with the pen of the speaker view. For anything else `⇧B` lays an empty
board over the slide.
#v(6pt)

== gap: left open until the class has said it

// The first two are revealed by a tap, on the slide or by their number in the
// speaker view. The third comes with the arrow key as well, on a step of its own.
// The last one has no answer: a tap opens it for typing.
#v(1fr)
#text(size: 25pt, side-by-side(
  split: (1.75fr, 1fr), gutter: 34pt, align: horizon,
  [
    Half of $6$ is #gap[3], and so

    $ x^2 + 6x + #gap[$9$] = (x + 3)^2 $

    The square needs #gap("square", reveal: auto)[$(b\/2)^2$].

    Your own: #gap("own", width: 7em)
  ],
  align(center, table(
    columns: 2, inset: (x: 18pt, y: 11pt), stroke: 1pt + t.muted, align: center,
    [$b$], [$(b\/2)^2$],
    [$2$], [$1$],
    [$6$], [$9$],
    [$10$], gap[$25$],
  )),
))
#v(1fr)

Your finger reveals, the pen writes into the gap. On paper it stays empty.
#v(14pt)
== collection: values the class calls out

// One collection, two views of it. The speaker types the numbers in the speaker
// view ("Values" in the bar) and shows them with "Result".
#speaker-note[
  Ask for a guess before "Result". One group alone looks unfair; let the
  sample grow under "Details".
]

#let dice = collection("Dice", fields: range(1, 7), groups: 6, total: 80)

80 throws per group. Until you show the result, the room sees who has finished
and no number.

#side-by-side(
  align: top,
  data-table(dice, height: 266pt),
  bar-chart(dice, percent: true, reference: 1/6, height: 266pt),
)

== Result: covered first, then for everyone

// The slide before is live, and so it is empty until somebody types: a
// collection takes no starting values. What a filled one looks like stands here
// as pictures, taken from a lesson made up for them; `medien/PROVENANCE.md` says
// how. On the left the desk while group 5 is being entered. On the right the
// room at the same moment, and one step later, after "Result".
//
// Paper shows the last version alone. The covered room is not lost there: the
// desk on the left carries the same ticks.
//
// Every picture is cut to the part this slide is about, and shown large. A
// hairline round the room: white on white it would look like a part of the slide.
#let ausschnitt(datei, von, bis, breite, alt: none, voll: (2360, 1640)) = {
  // Cut out of a shot; corners in pixels of the picture, whose size is `voll`.
  let k = breite / (bis.at(0) - von.at(0))
  block(width: breite, height: (bis.at(1) - von.at(1)) * k, clip: true, radius: 4pt,
      stroke: 0.75pt + t.border,
      place(top + left, dx: -von.at(0) * k, dy: -von.at(1) * k,
            image(datei, width: voll.at(0) * k, height: voll.at(1) * k, alt: alt)))
}
#let raum = (2560, 1440)

#speaker-note[
  Two pictures of one lesson, nothing on this slide can be typed into. The live
  one is the slide before.
]

#v(1fr)

#grid(
  columns: (372pt, 360pt), column-gutter: 1fr, align: top,
  {
    set block(spacing: 0pt)
    set par(spacing: 0pt)
    // The sheet itself, cut out of the shot of the whole speaker view.
    ausschnitt("medien/pult-values.png", (1428, 112), (2340, 848), 344pt,
      alt: "The sheet Values of the speaker view: the typed numbers of five groups.")
    v(10pt)
    text(fill: t.muted)[The desk: "Values"]
    v(12pt)
    anim([Under "Details" the sample can grow.], at: "2-", enter: "fade-up")
  },
  {
    set block(spacing: 0pt)
    set par(spacing: 0pt)
    alternatives(start: 1,
      ausschnitt("medien/pult-values-room.png", (76, 340), (1410, 1260), 360pt, voll: raum,
        alt: "The room: a tick per number, no value."),
      ausschnitt("medien/pult-result-bars.png", (1460, 380), (2430, 1270), 302pt, voll: raum,
        alt: "The room after Result: the bar chart in percent."),
    )
    v(10pt)
    alternatives(
      text(fill: t.muted)[The room: ticks, no number],
      text(fill: t.muted)[The room after "Result"], start: 1)
  },
)

#v(1fr)

== scatter-chart: a series of measurements

// `multiple: true` takes as many entries as the lesson brings. The fixed `axis`
// keeps a guess drawn into the empty chart in its place when the points arrive.
#let ohm = collection("Resistor", multiple: true, fields: (
  number-field("I", label: [$I$], unit: [A], min: 0, axis: (0, 0.6)),
  number-field("U", label: [$U$], unit: [V], min: 0, axis: (0, 12)),
))

Draw a guess first, then measure.

#side-by-side(
  split: (1fr, 1.5fr), gutter: 34pt, align: top,
  data-table(ohm, rows: 6, height: 290pt),
  scatter-chart(ohm, fit: "proportional", height: 290pt),
)

== The same kind of chart, once it is filled

// Again a picture, for the same reason: another series, a spring instead of a
// resistor, out of the same made-up lesson.
#v(1fr)

#side-by-side(
  split: (1.7fr, 1fr), gutter: 24pt, align: horizon,
  ausschnitt("medien/pult-result-line.png", (76, 336), (2440, 1280), 482pt, voll: raum,
    alt: "Five measurements of a spring as a table and as points, with the line s = 2.90 F."),
  stagger[
    - "Line" under "Details" adds the best fit.
    - A slip? "counts" leaves it out, and it stays stored.
    - "Save as CSV" takes all of it along.
  ],
)

#v(1fr)

== model: a device that keeps running

#speaker-note[
  Step two starts the engine, step three looks into the cylinder. A click on the
  engine switches the view by hand. The small one on the right is `model-still`,
  the picture that also stands on paper.
]

#let disc(x, y, r) = range(48).map(i => (x + r * calc.cos(i * 7.5deg), y + r * calc.sin(i * 7.5deg)))
#let pen = (paint: luma(20%), thickness: 0.05)
#let engine = {
  // The piston travels from -3.8 to -6.2, so the cylinder has to reach that far.
  shape((-6.4, -0.6), (-3.4, -0.6), (-3.4, 0.6), (-6.4, 0.6),
    paint: ((view: 0, fill: gray, stroke: pen), (view: 1, stroke: pen)))
  shape((-4.2, -0.55), (-3.8, -0.55), (-3.8, 0.55), (-4.2, 0.55),
    group: "piston", view: 1, fill: accent)
  shape(disc(0, 0, 1.6), group: "wheel", fill: accent.lighten(60%), stroke: pen)
  shape((-1.6, 0), (1.6, 0), group: "wheel", closed: false, stroke: pen)
  shape((-4, 0), (1, 0), group: "rod", closed: false,
    stroke: (paint: luma(20%), thickness: 0.16))
}
#let motion = ```js
return {
  start: s => { m.run = { w: 0 }; },
  step: (dt, s) => { m.run.w += dt * 2 * s.running; },
  draw: () => {
    const w = m.run.w, x = Math.cos(w), y = Math.sin(w);
    const k = x - Math.sqrt(25 - y * y);
    m.turn("wheel", w, 0, 0);
    m.outline("rod", [k, 0, x, y]);
    m.move("piston", k + 4, 0);
    m.aim("piston", k, 0.2);
  }
};
```.text
#side-by-side(split: (3fr, 1fr), align: horizon,
  model("engine", engine, height: 270pt, motion: motion,
    state: (running: 0),
    labels: ((name: "piston", text: "piston", at: (120pt, 20pt), target: (-4, 0.2)),),
    steps: (
      (2, (running: 1)),
      (3, (view: 1, camera: (-7, -1, -2.8, 1), visible: ("piston",))),
    )),
  model-still(engine, view: 1, height: 100pt))

The shapes are Typst, the motion is twelve lines of JavaScript.
#v(6pt)

== YouTube: one set of controls

#speaker-note[
  This example needs internet and HTTP(S), as on the gallery website.
  Open the presenter with `n`. Its media button and timeline control the stage;
  the preview follows muted. Try `k`, then `l` and `j`. If the browser blocks
  playback, click Play once on the stage. Page away: the video pauses.
  This clip repeats seconds 30–75. Audio and video use the same
  `start`, `end` and `loop` parameters. The timeline stays inside the clip.
]

// A key as a key, on this slide and on the last ones.
#let taste(k) = box(inset: (x: 7pt), outset: (y: 5pt), radius: 4pt, fill: t.surface,
  stroke: 1pt + t.muted, text(size: 18pt, font: "Fira Code", k))

#v(1fr)
#side-by-side(
  split: (1.6fr, 1fr), gutter: 30pt, align: horizon,
  embed(url: "https://www.youtube.com/embed/M7lc1UVf-VE",
    start: 30, end: 75, loop: true,
    width: 100%, height: 264pt,
    // On paper a drawing of the player: the clip lies on the net.
    fallback: box(width: 100%, height: 264pt, fill: rgb("#23303f"), {
      place(center + horizon, rect(width: 96pt, height: 66pt, radius: 14pt, fill: rgb("#c62e3a"), stroke: none))
      place(center + horizon, dx: 3pt, polygon(fill: white, stroke: none, (0pt, 0pt), (28pt, 16pt), (0pt, 32pt)))
      place(bottom + left, dx: 18pt, dy: -34pt, line(length: 90%, stroke: 4pt + luma(60%)))
      place(bottom + left, dx: 110pt, dy: -34pt, line(length: 140pt, stroke: 4pt + white))
      place(bottom + left, dx: 18pt, dy: -10pt, text(size: 15pt, fill: white)[0:30 to 1:15, again and again])
    })),
  [
    #taste[k] plays or pauses.

    #taste[j] #taste[l] ten seconds back or forward.

    #v(8pt)
    #code("typ", "#embed(url: ..,\n  start: 30, end: 75,\n  loop: true)", size: 17pt)
  ],
)

The keys work from the speaker view as well, and its preview stays muted.
#v(1fr)

== Embedding a foreign document

// `embed` puts arbitrary HTML into a sandboxed frame. `bridge:` gives that frame
// a name, and `bridge-job` sends it a dictionary on a given step. The package
// never reads it. What it means is known only to the document on the other
// side. This is exactly how `geogebra` drives its applets.
//
// A `+` at the start of a line is a list bullet in Typst and would throw the
// expression back into markup; the parentheses hold it in code.
//
// Everything in `em`: `embed` puts the deck's basic style in front of the
// document, and inside a zoomed frame one CSS pixel is exactly one point of the
// slide. So the lamp grows with the slides. Written as `78px` it would stay the
// size it has on a laptop even on a projector: measured against the slide,
// about a third as wide. A page that reflows on its own wants `zoom: false`
// instead, and then it spans real screen pixels.
#let lamp = (
  "<style>body{display:grid;place-items:center}"
  + "#p{width:7em;height:7em;border-radius:50%;background:"
  + t.muted.to-hex() + ";box-shadow:0 0 0 .5em "
  + t.border.to-hex() + ";transition:background .45s}</style>"
  + "<div><div id=p></div></div><script>"
  // Without this announcement the frame stays mute: the runtime marks a frame
  // live only once the document has said hello, and sends it nothing until then.
  // Said again until the mark is there: a frame this small is done before a deck
  // this large listens. Measured here, saying it once left the lamp dead.
  + "var n=0,ruf=setInterval(function(){"
  + "if(n++>100||frameElement?.dataset.live==='1')clearInterval(ruf);"
  + "else parent.postMessage({typstage:1,ready:1},'*');},100);"
  + "addEventListener('message',function(e){var d=e.data;"
  + "if(!d||d.typstage!==1||!d.jobs)return;"
  + "d.jobs.forEach(function(j){if(j.color)"
  + "document.getElementById('p').style.background=j.color;});});</script>"
)

#v(1fr)

#side-by-side(
  split: (1fr, 1.5fr), gutter: 30pt,
  embed(html: lamp, width: 100%, height: 250pt, bridge: "lamp",
        // In paged output nothing can run, and `embed` would leave a
        // labelled grey box. `fallback` puts the lamp at rest there, so
        // whoever holds the handout can see what the frame holds.
        fallback: circle(radius: 74pt, fill: t.muted,
                         stroke: 11pt + t.border)),
  stagger[
    - `embed(html: .., bridge: "lamp")` names the frame. `bridge-job` sends it a
      message on a step.
    - The page says it is ready with `postMessage`, or it gets nothing.
    - Paging back plays the run again.
  ],
)

// The three jobs sit on steps 2 to 4, where the three bullets come: the lamp is
// the proof that the sentence beside it is true. Step 1 shows it at rest, and
// the last job puts it back there.
#bridge-job("lamp", (color: live.to-hex()), at: 2)
#bridge-job("lamp", (color: done.to-hex()), at: 3)
#bridge-job("lamp", (color: t.muted.to-hex()), at: 4)

// `bridge-targets()` reports the names on the current slide, which is how a
// companion package can leave the applet unnamed when there is only one.
//
// The `context` sits inside the `anim`, not around it. Around it, the reveal
// holds the answer of a query, which may still change from one layout run to
// the next; inside, it holds the question, which never does. Measured on this
// deck: around it, "document did not converge" with two warnings; inside, none.
#anim(
  context text(fill: muted)[
    This slide has #bridge-targets().len() named target:
    #raw(bridge-targets().join(", ")).
  ],
  at: "4-", enter: "fade",
)

#v(1fr)

== GeoGebra: the same bridge, with a vocabulary

// The lamp on the last slide was a document of our own with three lines of
// JavaScript in it. An applet is the same arrangement with the words already
// written down: `geogebra` opens the frame, and the eight `ggb-*` calls are
// jobs over that same bridge. A deck that never calls `geogebra` carries none
// of this.
//
// The calls sit in the body of the slide they belong to -- that is where they
// are collected -- and they print nothing themselves.
//
// The fallback is drawn by hand rather than by CeTZ, so this deck keeps to the
// one package it is about. The last step animates without end, so there is no
// final state to draw; what stands on paper is the construction standing still
// at sixty degrees -- the circle, the point, the radius to it, and the sine
// hanging from it.
#let einheitskreis = {
  let r = 120pt
  let w = 2 * r + 30pt
  // Nicht `t`: so heisst weiter oben die Farbwelt des Decks.
  let winkel = 1.0472       // 60 degrees, where the drawing stands still
  let px = r * calc.cos(winkel)
  let py = r * calc.sin(winkel)
  box(width: w, height: w, {
    place(dx: w / 2 - r, dy: w / 2 - r,
          circle(radius: r, stroke: 2.5pt + t.muted, fill: none))
    place(line(start: (5pt, w / 2), end: (w - 5pt, w / 2),
               stroke: 1.5pt + t.border))
    place(line(start: (w / 2, 5pt), end: (w / 2, w - 5pt),
               stroke: 1.5pt + t.border))
    place(line(start: (w / 2 + px, w / 2), end: (w / 2 + px, w / 2 - py),
               stroke: 5pt + live))
    place(line(start: (w / 2, w / 2), end: (w / 2 + px, w / 2 - py),
               stroke: 5pt + t.muted))
    place(dx: w / 2 + px - 8pt, dy: w / 2 - py - 8pt,
          circle(radius: 8pt, fill: live, stroke: none))
  })
}

#v(1fr)

#side-by-side(
  split: (418pt, 1fr), gutter: 26pt, align: horizon,
  // Feste Breite statt `100%`, und der Ausschnitt hat dasselbe Verhältnis.
  // `ggb-view` setzt x und y getrennt, also streckt ein Bereich, der nicht zum
  // Kasten passt, eine Achse: gemessen wurde der Einheitskreis hier zur Ellipse,
  // ehe die beiden Verhältnisse zusammenfielen. 418 zu 290 ist 1,44, und 3,6 zu
  // 2,5 ist es auch.
  geogebra("circle", perspective: "G", width: 418pt, height: 290pt,
           grid: false, fallback: align(center, einheitskreis),
           link: "https://www.geogebra.org/calculator"),
  stagger[
    - `ggb-run` builds it, `ggb-view` and `ggb-style` set how it looks.
    - `ggb-tween` moves a value, #box[`ggb-set`] just sets it.
    - `ggb-show` and `ggb-hide` bring the sine; `ggb-animate` runs on without end.
  ],
)

// The construction, and the two legs kept back until step four. It stands from
// the start; the first bullet, on step two, names what is already there.
#ggb-run("k=Circle((0,0),1)", "t=Slider(0,6.2832,0.02)",
         "P=(cos(t),sin(t))", "s=Segment((cos(t),0),P)", "c=Segment((0,0),P)",
         target: "circle", at: "1-")
// Der Schieber selbst gehört nicht ins Bild, nur sein Wert.
#ggb-hide("t", target: "circle", at: "1-")
#ggb-set((t: 0), target: "circle", at: "1-")
#ggb-view(target: "circle", x: (-1.8, 1.8), y: (-1.25, 1.25),
          grid: false, at: "1-")
#ggb-style("k", target: "circle", at: "1-", color: t.muted,
           thickness: 3, label: false)
#ggb-style("P", target: "circle", at: "1-", color: live, point-size: 7)
#ggb-style("s", "c", target: "circle", at: "1-", thickness: 7, label: false)
#ggb-hide("s", "c", target: "circle", at: "1-")

// Step three, with the second bullet: the point travels a third of the way
// round, and the value it hangs on is counted up frame by frame in the browser.
#ggb-tween("t", target: "circle", to: 2.0944, at: 3, duration: 1100)

// Step four, with the third bullet: the radius and the sine, now that there is
// something to say about them.
#ggb-show("s", "c", target: "circle", at: 4)
#ggb-style("s", target: "circle", at: 4, color: live)

// And the same kind of value, set instead of travelled: the point sits at
// thirty degrees at once, where the sine is a half. That is the whole
// difference between `ggb-tween` and `ggb-set`.
#ggb-set((t: 0.5236), target: "circle", at: 4)

// Step five: GeoGebra's own, which has no end of its own.
//
// `t` is a slider and not a plain `t=0`, and that is the whole reason this
// step does anything. Measured on the built deck: with a free number,
// `isAnimationRunning()` stayed `false` through every sample and `t` sat at
// its last value. GeoGebra animates what has bounds to run between.
#ggb-animate("t", target: "circle", at: 5, speed: 0.4, trace: ("P",))

#v(1fr)

== The pointer reaches in

// This frame is *not* bridged. No `bridge:`, no jobs, nothing sent from the
// slide at all. What it answers to is a hand, and in the speaker view that
// hand is not in this window: `m` there swaps the pen for the pointer, the
// press and the drag travel as fractions of the stage, and the talk window
// turns them back into pixels of its own before dispatching the event inside
// the frame. Two windows of very different sizes therefore land on the same
// spot in the document.
//
// The wave is the control, and that is not decoration. A dispatched event
// reaches every listener, but it does not drive the browser's own widgets: a
// real `<input type=range>` was measured here and did not move, because a
// browser only drags its own slider for input it trusts. A checkbox and a
// button did answer, since a click carries its activation behaviour along.
// So anything that listens for itself works, and the way to build for this is
// to listen rather than to rely on a native control.
//
// Drawn as SVG rather than a canvas: a canvas allocates its pixels once, and
// inside a zoomed frame it would be enlarged afterwards. An outline has none
// to lose. `non-scaling-stroke` holds the line width where the viewBox is
// stretched to the shape of the box.
#let wave = (
  "<style>"
  + "body{display:flex;flex-direction:column;gap:.4em;overflow:hidden}"
  // The wave takes what is left over after the readout, so the frame is filled
  // whatever height the slide gives it.
  + "svg{flex:1;min-height:0;width:100%;display:block;cursor:grab;touch-action:none}"
  + "svg:active{cursor:grabbing}"
  + "#r{font-size:.85em;display:flex;flex-wrap:wrap;gap:.35em 1.2em}"
  + "#r b{font-variant-numeric:tabular-nums;font-weight:600}"
  + "</style>"
  + "<svg id=\"s\" viewBox=\"0 0 400 130\" preserveAspectRatio=\"none\">"
  + "<line x1=\"0\" y1=\"65\" x2=\"400\" y2=\"65\" vector-effect=\"non-scaling-stroke\""
  + " stroke=\"" + t.border.to-hex() + "\" stroke-width=\"1\"/>"
  + "<polyline id=\"w\" fill=\"none\" vector-effect=\"non-scaling-stroke\""
  + " stroke=\"" + live.to-hex() + "\" stroke-width=\"5\" stroke-linejoin=\"round\"/>"
  // A transparent sheet over the whole box, so a press anywhere counts and not
  // only one that happens to hit the line.
  + "<rect x=\"0\" y=\"0\" width=\"400\" height=\"130\" fill=\"transparent\"/>"
  + "</svg>"
  + "<div id=\"r\"><span>frequency <b id=\"fv\">2.0</b></span>"
  + "<span>amplitude <b id=\"av\">0.60</b></span>"
  + "<span style=\"opacity:.55\">drag me</span></div>"
  + "<script>"
  + "var S=document.getElementById('s'),W=document.getElementById('w');"
  + "var n=2,m=0.6,zieht=0;"
  + "function draw(){var p=[],i,x;"
  + "for(i=0;i<=240;i++){x=i*400/240;"
  + "p.push(x.toFixed(1)+','+(65-Math.sin(i/240*n*2*Math.PI)*m*58).toFixed(1));}"
  + "W.setAttribute('points',p.join(' '));"
  + "document.getElementById('fv').textContent=n.toFixed(1);"
  + "document.getElementById('av').textContent=m.toFixed(2);}"
  // Absolute position, not a delta: across the box sets the frequency,
  // distance from the middle line the amplitude. One gesture says both, and a
  // press that arrives without a preceding move still means something.
  + "function stelle(e){var b=S.getBoundingClientRect();if(!b.width)return;"
  + "var x=(e.clientX-b.left)/b.width,y=(e.clientY-b.top)/b.height;"
  + "n=Math.max(1,Math.min(6,1+x*5));"
  + "m=Math.max(0.05,Math.min(1,Math.abs(0.5-y)*2));draw();}"
  + "S.addEventListener('pointerdown',function(e){zieht=1;stelle(e);"
  + "e.preventDefault();});"
  // Move and release on the document: a pointer dragged past the edge of the
  // sheet would otherwise leave the wave standing halfway.
  + "document.addEventListener('pointermove',function(e){if(zieht)stelle(e);});"
  + "document.addEventListener('pointerup',function(){zieht=0;});"
  + "draw();"
  + "</script>"
)

#speaker-note[
  This is the slide to try it on. Press `m` and just hover: a dot follows your
  mouse on the wall, on this slide and on any other. Then drag across the wave.
  What moves is the one in the hall; the frame in front of you is the same
  document and follows the same gesture, so you can see what they see.
]

#v(1fr)

#side-by-side(
  split: (1.5fr, 1fr), gutter: 30pt,
  embed(html: wave, width: 100%, height: 280pt,
        // On paper nothing is dragged, so the fallback is the wave at the
        // setting it starts on.
        fallback: {
          let w = 430pt
          let h = 200pt
          let punkte = range(0, 145).map(i => {
            let x = i / 144.0
            (x * w, h / 2 - calc.sin(x * 2 * 2 * calc.pi) * h * 0.44)
          })
          curve(stroke: 5pt + live, curve.move(punkte.first()),
                ..punkte.slice(1).map(curve.line))
        }),
  stagger[
    - `m` in the speaker view swaps the pen for the pointer.
    - Drag there, and the wave moves on the wall.
    - Build the control yourself: a browser's own slider does not follow.
  ],
)

#v(1fr)

= In the room

== n: the speaker view

// The window everything in this section is worked from. The picture is one of
// the shots in `medien/`; the discs lie on it as fractions of its width and
// height, so they stay in place at any size.
//
// The disc in the text has no height of its own: a box as tall as the disc
// would push the lines apart, and a column beside the text would not share its
// baseline.
#let nummer(n) = text(size: 14pt, fill: white, weight: 700,
  top-edge: "cap-height", bottom-edge: "baseline", str(n))
#let marke(n) = circle(radius: 12pt, inset: 0pt, fill: live, stroke: 1.5pt + white,
  align(center + horizon, nummer(n)))
#let punkt-text(n, body) = par(hanging-indent: 34pt, {
  context box(width: 24pt, place(top + left,
    dy: -12pt - measure(nummer(0)).height / 2 - 0.5pt, marke(n)))
  h(10pt)
  body
})

#let teile = (
  ((43%, 3.3%), [*What the room sees*. `b` blacks it out, `e` freezes it.]),
  ((0.4%, 9.4%), [*The slide*. Write on it with the pen.]),
  ((60.3%, 5.4%), [*The note* for this step.]),
  ((31.8%, 88.5%), [*Up next* is the next step.]),
  ((1%, 90.2%), [*The bar*. Every button keeps its place.]),
)

#speaker-note[
  Press `n` now and compare: the same five parts. The first press opens the
  window, a later one brings it forward. Extend the screen, do not mirror it --
  otherwise the room reads this note.
]

#v(1fr)

#side-by-side(
  split: (1.5fr, 1fr), gutter: 26pt, align: horizon,
  layout(size => {
    let w = size.width
    let h = w * 1640 / 2360
    box(width: w, height: h, {
      image("medien/pult-notes-pen.png", width: w,
        alt: "The speaker view: header, slide with pen strokes, note with step 3 marked, next step and the bar.")
      for (i, ((x, y), _)) in teile.enumerate() {
        place(top + left, dx: x * w - 12pt, dy: y * h - 12pt,
          anim(marke(i + 1), at: str(i + 2) + "-", enter: "fade"))
      }
    })
  }),
  {
    set text(size: 20pt)
    set block(spacing: 0pt)
    set par(spacing: 0pt)
    for (i, (_, satz)) in teile.enumerate() {
      anim(punkt-text(i + 1, satz), at: str(i + 2) + "-", enter: "fade-up")
      v(16pt)
    }
    anim(text(fill: t.muted)[`,` opens "More", `?` lists all the keys.],
         at: "6-", enter: "fade")
  },
)

#v(1fr)

== Highlighter, eraser, and an empty board

#speaker-note[
  Open the speaker view with `n` and try it on this very slide: `⇧M`, a stroke
  through a word, `z` takes it back. Then `⇧B`.
]

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), gutter: 24pt, align: top,
  {
    set block(spacing: 0pt)
    set par(spacing: 0pt)
    ausschnitt("medien/pult-marker.png", (24, 112), (1412, 892), 310pt,
      alt: "A word problem, the given numbers marked yellow and the question green.")
    v(12pt)
    [`⇧M`: highlighter. The eraser takes a whole stroke or only that spot.]
  },
  {
    set block(spacing: 0pt)
    set par(spacing: 0pt)
    anim(ausschnitt("medien/pult-board.png", (24, 112), (1412, 892), 310pt,
      alt: "A board with squares: a triangle, its angles in colour, their sum 180 degrees."),
      at: "2-", enter: "fade-up")
    v(12pt)
    anim([`⇧B` or "Board": an empty board with squares, lines, dots or axes.],
      at: "2-", enter: "fade-up")
  },
)

#v(1fr)

#anim(grid(columns: (260pt, 1fr), column-gutter: 20pt, align: horizon,
  ausschnitt("medien/pult-marker.png", (704, 1482), (1408, 1606), 260pt,
    alt: "Part of the bar: four highlighter colours, highlighter, eraser, undo, drawing settings."),
  ["Drawing" has a colour of your own. In the deck: \
   #box(code("typ", "speaker-view: (pen: (colors: ..))", size: 17pt))],
), at: "3-", enter: "fade-up")

#v(1fr)

== m: a dot on the wall

// What the class sees of the speaker's hand. `m` in the speaker view used to
// reach into embedded frames and do nothing anywhere else; now hovering over
// the slide copy lights a dot on the wall, at the same fraction of the stage
// in both windows. The two dots below are the dot itself, drawn large: a core
// in the deck's accent, a light ring and a dark ring, the proportions of the
// runtime's own gradient. One ring cuts it out of a light slide, the other out
// of a dark one, which is why its colour is free.
#let punkt(d, grund) = box(width: 1.5 * d, height: d, fill: grund, stroke: 1.5pt + t.muted, {
  place(center + horizon, circle(radius: d * 0.39, fill: rgb("#000000c4")))
  place(center + horizon, circle(radius: d * 0.32, fill: rgb("#ffffffe8")))
  place(center + horizon, circle(radius: d * 0.25, fill: live))
})

#speaker-note[
  Open the speaker view with `n`, press `m` there and move the mouse over the
  slide: the dot on the wall follows. Page on and it goes; step on and it
  stays. The seam between the slide and this note is a handle: drag it left for
  more note, right for more slide. A double-click puts it back.
]

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), gutter: 34pt, align: horizon,
  {
    grid(columns: 2, column-gutter: 14pt,
      punkt(120pt, t.paper), punkt(120pt, themes.night.paper))
    v(14pt)
    [Seen on light and on dark ground.]
    v(14pt)
    code("typ", "room: (pointer: (size: 3%))\n// pointer: (color: green)\n// pointer: false", size: 18pt)
  },
  stagger[
    - `n` opens the speaker view, `m` there picks the pointer.
    - Move over the slide, and the dot on the wall follows. No button needed.
    - A step keeps it, the next slide takes it away.
  ],
)

#v(1fr)

== Notes that follow the step, and a solution only you see

// `/ 2:` belongs to step 2 of this slide, counted as the arrow key counts: the
// slide as it appears is step 1, the first line of the calculation is step 2.
// The table and the drawing do not stand between the lines but beside them.
#speaker-note[
  / 1: Let them look at the term for half a minute, no hands yet.
  / 2: Question: "Which number is missing for a square?"
  / 3:
    - Show: circle $+9$ and $-9$ in the same colour, together they are zero.
    - Mistake: $6$ is squared instead of $3$. Ask back: "What is $2b$ here?"
  / 4: Point at the lowest point of the curve before you say its name.
  / Fast ones: the same for $x^2 - 8x + 7$.
  #table(columns: 6,
    [$x$], [$-5$], [$-4$], [$-3$], [$-2$], [$-1$],
    [$y$], [$0$], [$-3$], [$-4$], [$-3$], [$0$])
  #block(width: 150pt, height: 130pt, {
    // f(x) = (x + 3)^2 - 4, one unit is 24pt, the origin at (130pt, 28pt).
    place(line(start: (0pt, 28pt), end: (150pt, 28pt), stroke: 1pt))
    place(line(start: (130pt, 0pt), end: (130pt, 130pt), stroke: 1pt))
    let punkt(x) = (130pt + x * 24pt, 28pt - ((x + 3) * (x + 3) - 4) * 24pt)
    let stellen = range(41).map(i => -5.2 + i * 0.11)
    place(curve(stroke: 2pt + accent,
      curve.move(punkt(stellen.first())),
      ..stellen.slice(1).map(x => curve.line(punkt(x)))))
    place(dx: 58pt - 3pt, dy: 124pt - 3pt, circle(radius: 3pt, fill: black))
  })
]

#solution[
  / 3: The added $9$ is $(6/2)^2$.
  / 4: Vertex $S(-3|-4)$, because $(x + 3)^2$ is never negative.
]

#side-by-side(
  split: (1fr, 1.2fr), gutter: 26pt, align: top,
  text(size: 26pt)[
    #v(6pt)
    // No bullets: a dash in front of a term reads as a minus sign.
    #stagger(
      $#hide($=$) x^2 + 6x + 5$,
      $= x^2 + 6x + 9 - 9 + 5$,
      $= (x + 3)^2 - 4$,
    )
  ],
  card(title: [Only on your screen])[
    #code("typ",
      "#speaker-note[\n  / 2: Which number is missing?\n  / 3: Mistake: 6 is squared.\n]\n#solution[Vertex $S(-3|-4)$]")

    `n` opens the view, `⇧S` the solution.
  ],
)

#v(1fr)
The file to hand out has neither: #box(code("sh", "--input typstage-audience=students", size: 17pt)).
`teacher` and `handout:` print both.
#v(1fr)

== One class, one lesson, one PDF

// The same talk in 7a and in 7b: what is written belongs to the class that is
// chosen. The sheet is cut out of a shot of the speaker view; both classes are
// made up. The command that sets such a state with Typst stands on the slide
// "On paper", and `annotations` at the top of this file is what reads it.
#speaker-note[
  Whoever creates no class is never asked for one. Without the speaker view,
  `⇧K` in the talk window opens the choice as well -- there the whole room reads
  the names.
]

#v(1fr)

#side-by-side(
  split: (1.1fr, 1fr), gutter: 30pt, align: horizon,
  ausschnitt("medien/pult-class.png", (1430, 110), (2338, 780), 392pt,
    alt: "The sheet Class: 7a chosen and saved, 7b, No class, a field for a new class, Save file and Load file."),
  stagger[
    - `⇧K` picks the class. Each keeps its own strokes, texts and values.
    - The browser remembers them. "Save file" keeps them for good.
    - "Lesson as PDF …" under `,` sets what the class has seen and written,
      without notes and solutions.
  ],
)

#v(1fr)

== 1 to 9: the class clock, from the keyboard

// The digits start the pinned clock: `3` three minutes, `7` seven, `0` ends
// it. No second window is needed -- one machine at a beamer is how most
// lessons are given -- and the clock stands on the slide instead of over it,
// so the task stays readable while it runs. `room: (clock: (step: 5))` above
// makes it read in fives; the last five seconds still count singly, because a
// clock that shows 00:00 while time is left sends the class home early.
//
// The dark box is a drawing of it, not the clock: on paper nothing runs. It
// reads 03:00 for the first five seconds, then 02:55.
//
// The list stands on the left for the clock's sake: pinned, it lands at the
// lower right of the stage, and there the slide leaves room.
#speaker-note[
  Press `3`: three minutes start on this slide and read in fives. Page on to
  the horn and the video -- the clock stays with the class and leaves both
  readable. Come back and press `0`.
]

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), gutter: 34pt, align: top,
  stagger[
    - `3` starts three minutes, `0` ends them.
    - It is pinned to the slide and grows with it.
    - On a slide with a `cue` or gaps the digits reveal those instead.
  ],
  {
    box(fill: rgb("#23262b"), radius: 14pt, inset: (x: 30pt, y: 22pt),
      text(fill: white, size: 76pt, weight: "bold", font: "DejaVu Sans Mono",
           top-edge: "cap-height", bottom-edge: "baseline", [03:00]))
    v(14pt)
    code("typ", "room: (clock: (step: 5))\n// 03:00, 02:55, 02:50, ..\n// clock: (digits: false)", size: 18pt)
  },
)

#v(1fr)

== sounds: a signal the class knows

// A key, a sound file, heard in the hall and only there: the speaker sits at
// the machine, the speakers are in the room. The file travels beside the HTML
// like the video does; the package ships none. This one is made for the deck
// -- three sawtooth tones out of `ffmpeg`, nobody's recording -- and the
// command that makes it stands in `medien/PROVENANCE.md`. The curve is those
// three tones summed over the first twelve milliseconds, before the filters
// round them off.
#let horn = {
  let w = 778pt
  let h = 100pt
  let n = 720
  let saege(f, s) = 2 * calc.fract(f * s) - 1
  let pkt = range(n + 1).map(i => {
    let t = i / n * 0.012
    // The shared time of the command, `ld(0)`: the rise from six percent
    // flat and the vibrato, so the teeth stand where the file has them.
    let s = (t - 0.003 * (1 - calc.exp(-t / 0.05))
             + 0.00012 * calc.sin(2 * calc.pi * 5.5 * t))
    let y = (0.34 * saege(311.13, s) + 0.30 * saege(369.99, s)
             + 0.24 * saege(493.88, s))
    (i / n * w, h / 2 - y / 0.88 * h / 2)
  })
  box(width: w, height: h, curve(stroke: 2.5pt + live,
    curve.move(pkt.first()), ..pkt.slice(1).map(curve.line)))
}

#speaker-note[
  Press `a`. With the speaker view open it sounds in the hall only, whichever
  window has the keyboard. The curve shows the first twelve milliseconds of the
  horn: three sawtooth tones.
]

#v(1fr)

#horn

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), gutter: 34pt, align: top,
  stagger[
    - Press `a`: the horn sounds, in the hall only.
    - #box(text(size: 0.95em, raw("a g i p q s u v w y"))) are free. Any other key stops
      the build.
  ],
  code("typ",
    "#show: presentation.with(\n  room: (sounds: (\n    a: \"medien/airhorn.mp3\",\n  )),\n)", size: 18pt),
)

#v(1fr)

== audio: a recording the slide carries

// The other way round from `room.sounds`: not a key that signals, but a
// recording the slide holds -- an interview, a bar of music, a pupil's own
// reading. It stands on the slide with the browser's own controls, and the
// presenter view can start, pause and seek it from the other window. On paper
// there is nothing to play, so the box says what it is.
//
// The file is the horn again: this deck ships one sound, and a tour that
// carries a second recording only to show a second name is a heavier download
// for nothing.

#speaker-note[
  The presenter's media row drives this one: `k` plays and pauses, `j` and `l`
  seek ten seconds. It is the slide's own recording, so the hall hears it
  whether or not the speaker view is open.
]

#v(1fr)

#align(center, audio("medien/airhorn.mp3", width: 560pt))

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), gutter: 34pt, align: top,
  stagger[
    - The browser draws the controls.
    - `start` and `end` cut out a passage, `loop` repeats it.
    - Paper shows a labelled box.
  ],
  code("typ",
    "#audio(\"medien/airhorn.mp3\",\n  width: 560pt)\n\n#audio(\"talk.mp3\",\n  start: 12, end: 20,\n  loop: true)", size: 18pt),
)

#v(1fr)

== ends-at: the music stops as the lesson starts

// A video before the lesson that ends on the bell instead of starting on a
// click. On entering the slide the runtime reads the video's length and
// starts it far enough in that its last frame falls on that minute. The
// drawing is that plan for a ten-minute video and a bell at 08:15, one room
// per step: unlocked at 08:11, at 07:50, and a minute after the bell, where
// "the next 08:15" would be twenty-three hours away and the plan is dropped.
// `build`, so that paper shows all three rows at once.
//
// The clip below is live and runs on this deck's bell: in the
// hour before 08:15 it waits on its first frame to end on the minute, at any
// other time it plays from the start.
#let glocken = build(from => {
  let w = 778pt
  // The column on the left holds the time the room is unlocked.
  let links = 100pt
  let zeile = 58pt
  let achse = 3 * zeile + 2pt
  // Minutes since midnight onto the axis, 07:45 to 08:27.
  let x(m) = links + (m - 465) / 42 * (w - links)
  let zwei(n) = if n < 10 { "0" + str(n) } else { str(n) }
  let uhr(m) = zwei(calc.quo(m, 60)) + ":" + zwei(calc.rem(m, 60))
  let balken(von, bis, farbe) = place(dx: x(von), dy: 4pt,
    rect(width: x(bis) - x(von), height: 20pt, fill: farbe, stroke: none))
  let reihe(offen, satz) = box(width: w, height: zeile, {
    place(dy: 4pt, text(weight: "bold", uhr(offen)))
    if offen > 495 {
      balken(offen, 505, live)
    } else if offen < 485 {
      place(dx: x(offen), dy: 14pt,
            line(length: x(485) - x(offen),
                 stroke: (paint: t.muted, thickness: 2.5pt, dash: "dashed")))
      balken(485, 495, live)
    } else {
      balken(485, offen, t.border)
      balken(offen, 495, live)
    }
    place(dx: x(offen) - 6pt, dy: 8pt, circle(radius: 6pt, fill: t.ink))
    place(dx: links, dy: 29pt, text(size: 18pt, fill: t.muted, satz))
  })
  box(width: w, height: achse + 24pt, {
    place(line(start: (links, achse), end: (w, achse), stroke: 1.5pt + t.muted))
    for m in (465, 480, 495) {
      place(dx: x(m), dy: achse - 4pt, line(length: 8pt, angle: 90deg,
                                          stroke: 1.5pt + t.muted))
      place(dx: x(m) - 40pt, dy: achse + 7pt,
            box(width: 80pt, align(center, text(size: 17pt, fill: t.muted,
                                                 uhr(m)))))
    }
    place(dx: x(495), dy: 0pt, line(length: achse, angle: 90deg,
                                    stroke: 2.5pt + t.ink))
    place(dx: x(495) + 34pt, dy: achse + 7pt, text(size: 17pt)[the bell])
    for (k, offen, satz) in (
      (1, 491, [starts six minutes in, plays the last four]),
      (2, 470, [waits, starts by itself at 08:05]),
      (3, 496, [too late: plays from the start]),
    ) {
      place(dy: (k - 1) * zeile, from(k, reihe(offen, satz)))
    }
  })
}, steps: 3)

#speaker-note[
  Three rooms, one ten-minute video: page through them. The clip below
  runs on this deck's bell: in the hour before 08:15 it waits on its first
  frame, at any other time it plays from the start.
]

#v(1fr)

#glocken

#v(1fr)

#grid(columns: (1fr, 178pt), column-gutter: 26pt, align: horizon,
  code("typ",
    "#show: presentation.with(room: (bell: \"08:15\"))\n#video(\"intro.mp4\", ends-at: auto)", size: 18pt),
  video("demo.mp4", width: 178pt, height: 100pt, muted: true,
    ends-at: auto, radius: 4pt, poster: image("demo-poster.png")),
)

#v(1fr)
= Look and output

== Themes are dictionaries

// One swatch: the colour itself next to its name. Written once here so the
// colours on this and the next slides are shown by the same shape.
#let swatch(c, name) = box({
  box(baseline: 0.12em, height: 0.85em, width: 0.85em, fill: c,
      stroke: 0.75pt + t.muted)
  h(0.4em)
  name
})

// The third way, taken rather than described. A theme is a dictionary, so one
// built here can be read straight back out again.
#let eigen = theme(paper: rgb("#fffdf6"), ink: rgb("#22252b"),
                   accent: rgb("#0f766e"), muted: rgb("#5b6472"))

// A slide in small, drawn out of the entries of the dictionary it is given:
// ground, title, points and box take `paper`, `ink`, `muted` and `accent`.
#let probe(w, wie) = box(width: 246pt, height: 138pt, fill: w.paper, stroke: 1pt + t.muted, {
  let strich(x, y, b, h, f) = place(dx: x, dy: y, rect(width: b, height: h, fill: f, stroke: none))
  place(dx: 14pt, dy: 14pt, text(size: 20pt, weight: 700, fill: w.ink, wie))
  for (i, b) in (90pt, 74pt, 84pt).enumerate() {
    strich(14pt, 56pt + i * 24pt, 9pt, 9pt, w.accent)
    strich(30pt, 57pt + i * 24pt, b, 7pt, w.muted)
  }
  strich(146pt, 54pt, 86pt, 66pt, w.accent)
})
#let blau = themes.lesson + (accent: rgb("#1d4ed8"))

#v(1fr)

#grid(columns: (246pt,) * 3, column-gutter: 1fr, row-gutter: 14pt,
  probe(themes.night, [Take one]), probe(blau, [Change one]), probe(eigen, [Build one]),
  code("typ", "themes.night", size: 18pt),
  code("typ", "themes.lesson +\n  (accent: blue)", size: 18pt),
  code("typ", "theme(paper: ..,\n  ink: ..,\n  accent: ..)", size: 18pt),
)

#v(1fr)

The package brings #(themes.len() - 1) themes. Each is a plain dictionary, so `+` changes it.

#anim([From #swatch(eigen.paper)[paper], #swatch(eigen.ink)[ink] and #swatch(eigen.accent)[accent]
  `theme(..)` filled in all #eigen.keys().len() entries.],
  at: 2, enter: "fade-up")

#v(1fr)

== Nine themes for the classroom

// The pieces are cut out of `assets/themes-classroom.png`, the picture the
// README shows: one slide in all nine, made by `bau-themenbild.py`.
#let klassen-themes = themes.keys().filter(n => n not in
  ("default", "lesson", "editorial", "stage", "night", "legacy"))
#let kachel(i, b) = {
  // Corners in pixels of the picture, 2000 by 1320.
  let (x, y) = ((31, 687, 1343).at(calc.rem(i, 3)), (31, 462, 894).at(calc.quo(i, 3)))
  let k = b / 626
  box(width: b, height: 353 * k, clip: true, place(top + left, dx: -x * k, dy: -y * k,
    image("../assets/themes-classroom.png", width: 2000 * k, height: 1320 * k,
      alt: "The same slide in the theme " + klassen-themes.at(i))))
}

#v(1fr)

#grid(columns: 2, column-gutter: 1fr, align: horizon,
  grid(columns: 3, column-gutter: 12pt, row-gutter: 7pt,
    ..range(9).map(i => {
      set block(spacing: 5pt)
      kachel(i, 158pt)
      block(text(size: 17pt, klassen-themes.at(i)))
    })),
  block(width: 238pt)[
    #code("typ", "presentation.with(\n  theme: \"labor\",\n  class: \"PH-09\")", size: 18pt)

    They match the worksheets of the package *arbeitsblatt*.

    #strong[#subject-line("PH-09")] and the colour come from the class code.
  ],
)

#v(1fr)

== Every subject has its colour

// The four helpers behind the class code are exported, so a deck can colour
// its own pieces the same way: here they are called rather than described.
#v(1fr)

#grid(columns: (1fr,) * 3, column-gutter: 12pt, row-gutter: 12pt,
  ..subject-accents.pairs().map(((k, c)) => block(width: 100%, height: 58pt, fill: c,
    inset: (x: 14pt), align(horizon, text(fill: white, size: 20pt)[
      *#k*~~#subject-names.at(k)]))))

#v(1fr)

#anim([`class-accent("PH-9")` gives #swatch(class-accent("PH-9"))[this colour] for your
  drawings.], at: 2, enter: "fade-up")

#v(1fr)

== Palettes: five sets of colours

// A palette is colour on its own, apart from fonts and sizes. Five ship with
// the package, and those five are held to a contrast contract by an assertion
// in `palettes.typ`: a palette that misses it does not compile. `contrast` is
// the instrument -- the WCAG ratio of two colours, 1 to 21 -- and
// `palette-report` is the reading it takes, one row per pair.
//
// The numbers are measured while this deck compiles, so the slide cannot go
// stale when a colour moves.
#let streifen(name) = {
  let p = palettes.at(name)
  box(width: 372pt, height: 48pt, fill: p.paper, stroke: 1pt + t.muted, {
    place(left + horizon, dx: 14pt, text(size: 24pt, weight: 600, fill: p.ink, name))
    for (i, k) in ("accent", "muted", "border", "surface").enumerate() {
      place(right + horizon, dx: -14pt - (3 - i) * 44pt,
        rect(width: 36pt, height: 28pt, fill: p.at(k), stroke: 0.75pt + p.muted))
    }
  })
}

#v(1fr)

#side-by-side(
  split: (372pt, 1fr), gutter: 34pt, align: horizon,
  stack(spacing: 12pt, ..("light", "mono", "textbook", "parchment", "dark").map(streifen)),
  {
    let bericht = palette-report(palettes.dark).slice(0, 4)
    [`palette-report(palettes.dark)`]
    v(6pt)
    set text(size: 19pt)
    table(
      columns: (1fr, auto, auto),
      stroke: none,
      inset: (x: 0pt, y: 6pt),
      column-gutter: 16pt,
      align: (left, right, right),
      table.header([], [*is*], [*at least*]),
      ..bericht.map(f => (
        [#f.pair],
        [#calc.round(f.ratio, digits: 1)],
        text(fill: if f.ok { done } else { live })[#f.min],
      )).flatten(),
    )
    v(6pt)
    set text(size: 22pt)
    [`contrast(black, white)` is #calc.round(contrast(black, white)), the largest there is.]
  },
)

#v(1fr)

== What else the package hands out

// Everything here prints its own value instead of describing it: the numbers
// and file names below are read out of the package while it compiles, so this
// slide cannot go stale when the package moves on.
#let pt-zahl(x) = [#calc.round(x.pt(), digits: 1)~pt]

#v(1fr)

#side-by-side(
  split: (1.1fr, 1fr), gutter: 40pt, align: horizon,
  {
    // The stage at 44 percent, its margin at the same scale.
    let k = 44%
    let (w, h, m) = (slide-width * k, slide-height * k, slide-margin * k)
    align(center)[`slide-width` = #pt-zahl(slide-width)]
    v(4pt)
    box(width: w, height: h, stroke: 2pt + t.ink, {
      place(dx: m, dy: m, rect(width: w - 2 * m, height: h - 2 * m, fill: t.surface,
        stroke: (paint: live, thickness: 1.5pt, dash: "dashed")))
      place(center + horizon, align(center)[
        `slide-height` = #pt-zahl(slide-height) \
        #text(fill: live)[`slide-margin` = #pt-zahl(slide-margin)]
      ])
    })
  },
  stagger[
    - The default palette: \
      #swatch(dark)[`dark`] #swatch(accent)[`accent`] \
      #swatch(paper)[`paper`] #swatch(muted)[`muted`]
    - `runtime-version` is #runtime-version.
    - `runtime-files`: \
      #runtime-files.map(f => raw(f.name)).join(linebreak())
  ],
)

#v(1fr)

== What the deck knows about itself

// `info()` is the same reading the built-in chrome takes. Every number the
// package prints on a slide -- the footer, the fraction, the length of the
// progress bar -- comes out of this one function and out of no second count,
// so a hand-built footer and the built-in one cannot disagree. That is the way
// to build your own chrome without forking the theme.
//
// `class-clock` is the third thing a slide records about itself, and the only
// one that is not a number to print: how long the work on this slide is meant
// to take. It starts nothing. `Shift+T` in the speaker view offers the number,
// the speaker confirms or changes it, and only then does the clock run -- or
// the speaker just presses the digit, in either window.
#class-clock(2)

#speaker-note[
  Press `Shift+T` here, or simply `2`. The two minutes are the deck's
  suggestion, not a countdown that started behind your back.
]

#v(1fr)

#side-by-side(
  split: (1fr, 1.15fr), gutter: 34pt, align: horizon,
  context {
    let deck = info()
    align(center, stack(spacing: 18pt,
      text(size: 110pt, weight: 700, fill: live, top-edge: "cap-height", bottom-edge: "baseline")[#deck.slide.number],
      [slide of #deck.slide.total, in section #deck.section.number of #deck.section.total],
      `info()`))
  },
  context {
    let teile = deck-outline()
    let laengste = calc.max(..teile.map(a => a.count))
    // One bar per section, as long as it has slides.
    grid(columns: (auto, 1fr), column-gutter: 14pt, row-gutter: 14pt, align: horizon,
      ..teile.map(a => (
        [#a.title],
        { box(baseline: 15%, width: 74% * (a.count / laengste), height: 22pt, fill: if a.number == info().section.number { live } else { t.border })
          h(8pt); strong[#a.count] },
      )).flatten())
    v(4pt)
    align(center)[`deck-outline()`]
  },
)

#v(1fr)

#anim([Both read what every slide already carries, the same in HTML and PDF.],
  at: "2-", enter: "fade")

#v(1fr)

== contents: the deck lists itself

// `deck-outline()` one floor up, made into something a reader can click.
// The list is not written by hand: it is the deck's own structure, so it
// cannot fall out of step with the slides it names.
#v(1fr)

#side-by-side(
  split: (1fr, 1fr), gutter: 40pt, align: horizon,
  {
    code("typ",
      "== Contents\n#contents()\n\n// where we stand\n#contents(highlight: true)", size: 20pt)
    v(12pt)
    [Every entry is a link to its section. A click there leads back.]
  },
  contents(highlight: true),
)

#v(1fr)

#anim([`from:` and `to:` take a part of it, `number:` and `title:` redraw a column.],
  at: 2, enter: "fade-up")

#v(1fr)

== section-back: the way back

// Every section slide carries a link back to the contents at its foot. The
// theme keeps the place and the link; `section-back:` on `presentation` gives
// the body, and this deck's own call stands in the listing -- the one at the
// top of this file, so every section slide of the tour carries it. A `text`
// of one's own inside the body beats the accent, which is the way to a
// different colour on a ground where the accent reads too quietly.
#v(1fr)

#side-by-side(
  split: (1fr, 1fr), gutter: 34pt, align: horizon,
  // The section slide of this deck, drawn, with the link where it stands.
  box(width: 372pt, height: 209pt, fill: live.darken(5%), {
    set text(fill: white)
    place(dx: 24pt, dy: 66pt, text(size: 40pt, weight: 700)[6])
    place(dx: 24pt, dy: 112pt, text(size: 26pt, weight: 700)[Look and output])
    place(bottom + right, dx: -14pt, dy: -12pt,
      box(stroke: 2pt + white, inset: 7pt, text(size: 18pt)[Back to contents · slide 1]))
  }),
  code("typ",
    "#show: presentation.with(\n  section-back: back =>\n    [#back.word · slide\n     #back.contents.number],\n)\n\n// section-back: [To the plan]\n// section-back: none", size: 18pt),
)

#v(1fr)

#anim([It leads to the nearest contents before it. `none` drops the link.],
  at: 2, enter: "fade-up")

#v(1fr)

== When the slide is not enough

// The only slide of this deck that stands on a canvas larger than itself, and
// it has to: a slide that says the view pans has to pan. The calculation runs
// on line by line past the bottom edge; nothing here declares a size. In the
// talk the first steps stand still and the view follows from the step that
// would leave the stage; the head stays where it is, as its own layer. On
// paper the whole canvas comes onto the page, fitted, with the line
// underneath that says what happens in the talk -- that line is what the
// reader of the PDF sees instead of the pan.
#let gross(formel) = text(size: 34pt, formel)
#stagger(dim: true)[
  When a calculation grows longer than the slide, the view moves along.
][
  #gross($ 5x + 8 = 2x + 20 $)
][
  #gross($ 3x + 8 = 20 $)
][
  #gross($ 3x = 12 $)
][
  #gross($ x = 4 $)
][
  Does it fit? Put $4$ into both sides:
][
  #gross($ 5 dot 4 + 8 = 28 $)
][
  #gross($ 2 dot 4 + 20 = 28 $)
][
  Both sides give 28, so $x = 4$ is right.
][
  The title stays where it is, and the lines pass under it.
]

// The label is this slide's name for good: strokes of a class find it by that
// name, even once the title reads differently. In a call it is `key:`.
== On paper: an outline, and a page per step <on-paper>

// Two things the PDF of this deck does without a line of its own. It carries
// an outline, a bookmark for every slide with a title, under its section --
// a slide without one stays out -- so the reader's sidebar lists the talk.
// And under `pages: "step"` every step gets a page; the outline still names
// each slide once. This deck cannot show that one at work -- it has to come
// out one page per slide -- so the listing quotes it.
//
// The list on the right is `stagger(dim: true)`: in the talk each point rests
// dimmed when the next one comes. On paper `after` does nothing and a page
// shows every step at once, so the page of this slide prints all three -- it
// used to print the last one alone, without a word.
#v(1fr)

#side-by-side(
  split: (1.12fr, 1fr), gutter: 30pt, align: horizon,
  {
    code("sh", "typst compile tour.typ tour.pdf")
    v(8pt)
    code("sh",
      "# with what class 7a wrote\ntypst compile tour.typ 7a.pdf \\\n  --input typstage-annotations=7a.json")
    v(8pt)
    code("typ",
      "// a page per step\n#show: presentation.with(\n  pages: \"step\")")
  },
  stagger(dim: true)[
    - The PDF has a bookmark for every slide, under its section.
    - `pages: "step"` gives each step a page of its own.
    - What rests dimmed in the talk stands in full on paper.
  ],
)

#v(1fr)

== bundle: three outputs, one run

// The one function of the package this deck cannot show at work, and it gets a
// slide of its own for saying so.
#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [In the file])[
    #code("typ",
      "#bundle(\n  html: \"talk.html\",\n  slides: \"slides.pdf\",\n  handout: \"handout.pdf\",\n)[\n  == A slide\n]", size: 18pt)
  ],
  card(title: [One command])[
    #code("sh",
      "typst compile \\\n  --features bundle,html \\\n  --format bundle \\\n  talk.typ out", size: 18pt)

    Typst 0.15 can write several files in one run.
  ],
)

#anim(callout(kind: "info", title: [Quoted here, not called])[
  A file with `bundle` compiles *only* with `--format bundle`.
], at: 2, enter: "fade-up")

#v(1fr)

==

// `#invert` is the heading notation's way of saying `slide(invert: true)`: a
// marker, like `#pause`, because a heading carries no arguments. It is only
// looked for and never split on, so it is found however deeply it is nested --
// but not where the content is handed to a closure, which is `context`, `fit`,
// `anim`, `card` and `alternatives`. Measured, those five are the whole of it.
//
// It prints nothing and may stand anywhere in the body. It inverts the whole
// slide either way, not the part after it.
#invert
#transition("fade")

#v(1fr)

#statement(size: 1.9em)[
  Every function once, \
  and all of it in one file.
]

// Named and not passed over: the subtitle promises every function.
#align(center)[
  Only `desmos` is missing. It works like GeoGebra, but needs a key of your own.
]

#v(1fr)

== Where to start

// Das Zeichen klein, als Quelle für den Flug auf die letzte Folie. Es steht
// als SVG im Paket und ist von Typst gesetzt wie alles andere auch; die
// Schrift ist beim Ausgeben in Pfade umgesetzt, es hängt also an keiner
// installierten Schrift.
#place(top + right, dy: -46pt, morph(<zeichen>, match: "block",
                     image("../assets/logo.svg", width: 130pt)))

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [The whole file])[
    #code("typ",
      "#import \"@preview/typstage:0.7.0\": *\n#show: presentation.with(\n  title: [My talk])\n= First section\n== First slide\nOne point.", size: 15pt)
  ],
  card(title: [The two commands])[
    #code("sh",
      "typst compile talk.typ talk.html \\\n  --format html --features html\n\ntypst compile talk.typ slides.pdf", size: 15pt)
  ],
)

#v(1fr)

// The keys the runtime actually listens for, read out of its own key handler
// rather than out of memory. `s` for the speaker note and `p` for a print view
// stood here for a while and neither exists: there is no branch for either,
// in the talk window or in the speaker view.
#anim({
  set text(size: 19pt)
  grid(columns: 4, column-gutter: 1fr, row-gutter: 12pt,
    [`→` `←` one step], [`n` speaker view], [`⇧B` board], [`1`--`9` clock, point or gap],
    [`o` overview], [`f` full screen], [`⇧K` class], [`0` clock off, `a` the horn],
    [`Home` `End`], [`b` black], [`?` all keys], [])
}, at: 2, enter: "rise")

#v(1fr)
==

// Der letzte Beweis in eigener Sache: dasselbe Zeichen, eine Folie weiter,
// groß. `match: "block"` -- ein Bild hat keine Glyphen, die man paaren
// könnte, und paarweise gematcht würde ein Schwarm daraus statt einer
// Bewegung.
#transition("fade")

#v(1fr)

#align(center, morph(<zeichen>, match: "block",
                     image("../assets/logo.svg", width: 520pt)))

#v(1fr)

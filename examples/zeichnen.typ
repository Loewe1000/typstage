// A drawing that comes into being while the room watches.
//
//   typst compile zeichnen.typ zeichnen.html --format html --features html
//   typst compile zeichnen.typ zeichnen.pdf
//
// "The Metre That Almost Was": five lengths of string, one stopwatch, and why
// a pendulum that beats seconds is 99.4 cm long -- the length the French very
// nearly called a metre in 1791.
//
// Two ways of drawing, each on what it is made for. The diagrams grow in
// stages (`build`), because a lilaq diagram is 64 stroked paths -- grid,
// ticks, frame, marks -- and a pen would set off along all of them at once.
// The geometry is drawn with a pen (`enter: "draw"`), because it is six long
// strokes over three steps and an eye can follow every one of them. The manual
// counts out which drawing packages hand out outlines that can be traced.
//
// This deck needs two foreign packages, and the build already needed both:
// the manual imports cetz 0.5.2 and lilaq 0.6.0 the same way, and the example
// check compiles those. They resolve from the package cache or are fetched on
// first compile.

#import "@preview/typstage:0.7.0": *
#import "@preview/cetz:0.5.2"
#import "@preview/lilaq:0.6.0" as lq

// Theme and palette separately, which no other example does. The layout is the
// default one; the colours are those of a German maths textbook. A palette is
// only the eight colours, so anything the deck draws itself reaches into `p`
// and not into `t`: the theme keeps its own accent, and a drawing that used it
// would sit in one colour on slides in another.
#let t = themes.default
#let p = palettes.textbook

// Three meaning colours, fixed once and handed in everywhere. They follow the
// convention of the textbook this palette was measured from: vermilion is what
// we measured, blue is what the theory claims, grey is a construction line,
// which is neither.
#let messung = p.strong
#let modell = p.accent
#let hilfs = p.muted

// One size for everything written into a drawing. The slide is 842 pt wide,
// and what is smaller than about 16 pt on it cannot be read from the back row.
#let klein = 17pt
#let gross = 22pt

#show: presentation.with(
  theme: t,
  palette: p,
  title: [The Metre That Almost Was],
  subtitle: [Five lengths of string, one stopwatch, and the second that
             nearly defined the metre],
  author: [Physics · Year 11],
  date: [12 October 2026],
  // A plain cross-fade. Four slides carry a drawing that builds itself, and a
  // page that shoves the last one aside would be the largest movement on a
  // slide whose whole point is a much smaller one.
  transition: "fade",
  transition-duration: 420,
  duration: 520,
  // Most bodies here are one figure and two lines. Without this they cling to
  // the top edge with the drawing hanging under the title.
  style: it => { set par(justify: false); v(1fr); it; v(1fr) },
)

// ── The measurements ────────────────────────────────────────────────────────
// Five lengths, each timed over ten swings. Checkable rather than decorative:
// 2π·sqrt(L/9.81) gives 0.897, 1.269, 1.554, 1.794 and 2.006, so what stands
// below is a few milliseconds of scatter and not invented numbers.

#let laenge = (0.20, 0.40, 0.60, 0.80, 1.00)   // m
#let dauer = (0.90, 1.28, 1.55, 1.79, 2.01)    // s
#let wurzel = laenge.map(calc.sqrt)

// The same five for the table. Written out rather than computed: Typst drops a
// trailing zero, and a column of measurements in which 0.20 reads as 0.2 says
// the stopwatch was read to one digit when it was read to two.
#let messwerte = (([0.20], [0.90]), ([0.40], [1.28]), ([0.60], [1.55]),
                  ([0.80], [1.79]), ([1.00], [2.01]))

// The two claims, sampled finely enough that neither shows its corners.
#let fein = range(1, 53).map(i => i * 0.02)              // 0.02 … 1.04
#let gerade = fein.map(l => 2.01 * l)                    // T ~ L
#let bogen = fein.map(l => 2.006 * calc.sqrt(l))         // T = 2π sqrt(L/g)

// Two points are enough for a straight line, and a straight line drawn from
// two points cannot bend where nobody looked.
#let stuetze = (0, 1.06)


= A clock made of string

== What sets the beat?

#speaker-note[
  Take the guesses before showing anything. Somebody always says the mass, and
  that guess has to be in the room before it is knocked down -- otherwise the
  measurement answers a question nobody asked.
]

// The three candidates stand in the drawing as well, each at the place it is
// about: the list asks, and the picture shows what is being asked after.
#let kandidaten = cetz.canvas(length: 62pt, {
  import cetz.draw: *
  let faden = 2.35
  let auslenkung = 32deg
  let ort(w) = (faden * calc.sin(w), -faden * calc.cos(w))
  line((-1.0, 0), (1.0, 0), stroke: 1.4pt + p.ink)
  for i in range(0, 7) {
    line((-0.85 + i * 0.3, 0), (-1.0 + i * 0.3, 0.2), stroke: 0.8pt + hilfs)
  }
  line((0, 0), ort(0deg), stroke: (paint: hilfs, thickness: 1pt, dash: "dashed"))
  line((0, 0), ort(-auslenkung), stroke: (paint: hilfs, thickness: 1pt, dash: "dashed"))
  circle(ort(-auslenkung), radius: 0.24, fill: p.paper, stroke: (paint: hilfs, thickness: 1pt, dash: "dashed"))
  line((0, 0), ort(auslenkung), stroke: 1.6pt + p.ink)
  circle((0, 0), radius: 0.06, fill: p.ink, stroke: none)
  circle(ort(auslenkung), radius: 0.24, fill: p.ink, stroke: none)
  arc((0, 0), start: -90deg - auslenkung + 8deg, stop: -90deg + auslenkung - 8deg,
      radius: faden, anchor: "origin", stroke: 1.8pt + modell,
      mark: (start: ">", end: ">", fill: modell, stroke: modell))
  content((0, -faden - 0.36), text(size: klein, weight: "bold", fill: modell)[width])
  content((ort(auslenkung).at(0) / 2 + 0.16, -faden / 2 * calc.cos(auslenkung) + 0.12),
          text(size: klein, weight: "bold", fill: modell)[length], anchor: "west")
  content((ort(auslenkung).at(0) + 0.32, ort(auslenkung).at(1)),
          text(size: klein, weight: "bold", fill: modell)[mass], anchor: "west")
})

// `easing: "out-quad"` on the list. Three candidates that are equally likely
// as far as the class knows should arrive at an even pace, without the small
// run-up the house curve gives each of them.
#side-by-side(
  split: (1fr, 270pt),
  align: horizon,
  [
    A pendulum keeps time. What decides how fast?

    #stagger(easing: "out-quad", start: 2)[
      - the *mass*: heavier, so slower?
      - the *width*: a longer way, a longer time?
      - the *length*: and in what proportion?
    ]
  ],
  align(right, kandidaten),
)

#anim(callout(title: [Two of the three are out after one lesson])[
  A rubber and a bolt on equal strings keep step. Started at $5degree$ and at
  $20degree$, two pendulums drift by a fourteenth of a swing in ten.
], at: 5, enter: "fade-up")

== Five lengths, one stopwatch

#speaker-note[
  Ten swings and divide, never one. A stopwatch is worth about a tenth of a
  second in a human hand, and a tenth spread over ten swings is a hundredth.
]

// The three rows that double stand out in the table, so the eye has the pair
// before the sentence beside it names it.
#let doppelt = ([0.20], [0.40], [0.80])
#side-by-side(
  split: (230pt, 1fr),
  gutter: 34pt,
  align: horizon,
  table(
    columns: (1fr, 1fr),
    align: center,
    table.header([$L$ in m], [$T$ in s]),
    ..messwerte.map(((l, d)) => if l in doppelt {
      (text(fill: messung, weight: "bold", l), text(fill: messung, weight: "bold", d))
    } else { (l, d) }).flatten(),
  ),
  stagger(start: 2)[
    - Five strings, a nut on each. Ten swings timed, divided by ten.
    - Double the length, $0.20$ to $0.40$: the period goes from $0.90$ to
      $1.28$, not to $1.80$.
    - Double it again, to $0.80$: it goes to $1.79$.
    - Twice the length, but *not* twice the period.
  ],
)

== The points refuse a straight line

#speaker-note[
  Let the straight line stand for a moment before the curve comes. It is the
  guess the class made two slides ago, and it deserves to be seen failing at
  the short end, where it is worst.
]

// A lilaq diagram is one piece: Typst hands out the finished setting, and what
// was a data series in it cannot be reached from outside any more. So the
// drawing is asked for once per stage, and `from` says which piece is due
// when. The measured points carry no number and therefore stand there from the
// first stage on.
//
// Why a piece that is not due yet is made of air rather than left out: lilaq
// computes its axes over everything it is handed. A series that was missing
// would take its share of the scale with it, and the ticks would jump the
// moment the curve arrived. A colour becomes the same colour with alpha 0, so
// the series is still in the data and still worth nothing to the eye.
//
// The `anim` above the drawing is not decoration. Entering a slide shows no
// entrances -- the runtime only restores the state -- so a drawing on step one
// would simply be there, and would never be seen to grow. It needs a step in
// front of it.
//
// The two names stand at their curves and not in a legend: a legend is a second
// place to look at, and here the drawing has room of its own.
#let diagramm = lq.diagram.with(
  width: 428pt, height: 236pt,
  xlim: (0, 1.08), ylim: (0, 2.3),
  xaxis: (ticks: (0, 0.2, 0.4, 0.6, 0.8, 1.0), subticks: none),
  yaxis: (ticks: (0, 0.5, 1, 1.5, 2), subticks: none),
)
#let neben(zeichnung, text-dazu) = side-by-side(
  split: (500pt, 1fr),
  gutter: 24pt,
  align: horizon,
  zeichnung,
  text-dazu,
)

#neben(
  build(start: 3, from => text(size: klein, diagramm(
    xlabel: [length $L$ in m], ylabel: [period $T$ in s],
    // Stage 2: the guess.
    lq.plot(fein, gerade, color: from(2, hilfs), mark: none,
            stroke: from(2, (paint: hilfs, thickness: 1.8pt, dash: "dashed"))),
    lq.place(0.52, 0.72, from(2, text(size: gross, fill: hilfs)[$T tilde L$])),
    // Stage 3: what the points actually do.
    lq.plot(fein, bogen, color: from(3, modell), mark: none,
            stroke: from(3, 2.4pt + modell)),
    lq.place(0.28, 1.55, from(3, text(size: gross, fill: modell)[$T tilde sqrt(L)$])),
    lq.scatter(laenge, dauer, color: messung, size: (520,) * 5),
  )), steps: 3),
  [
    #anim(at: 2)[Five points, and the straight line we half expected.]

    #anim(at: 6, callout(title: [At $L = 0.20$ m])[
      The line asks for $0.40$~s. The stopwatch said $0.90$~s.

      Not a bad line: a different shape.
    ])
  ],
)

== Take the root and it straightens

#speaker-note[
  This is the move worth teaching, not the answer. If a curve looks like a
  root, plot against the root and see whether it goes straight. A straight
  line is the only shape an eye can judge.
]

#neben(
  build(start: 3, from => text(size: klein, diagramm(
    xlabel: [$sqrt(L)$ in $sqrt(upright(m))$], ylabel: [period $T$ in s],
    lq.plot(stuetze, stuetze.map(x => 2.010 * x), color: from(2, modell),
            mark: none, stroke: from(2, 2.4pt + modell)),
    lq.place(0.36, 1.36, from(2, text(size: gross, fill: modell)[$T = k sqrt(L)$])),
    // Stage 3: the slope, read off the line the way it is read off in a book.
    lq.plot((0.55, 0.95, 0.95), (1.106, 1.106, 1.910),
            color: from(3, p.ink), mark: none,
            stroke: from(3, (paint: p.ink, thickness: 1.6pt, dash: "dashed"))),
    lq.place(0.76, 0.86, from(3, text(size: gross)[$k approx 2.01$])),
    lq.scatter(wurzel, dauer, color: messung, size: (520,) * 5),
  )), steps: 3),
  [
    #anim(at: 2)[The same five points, now against $sqrt(L)$.]

    #anim(at: 6, callout(title: [And $k$ is not ours])[
      $k = 2 pi slash sqrt(g)$

      It hands back
      #box($g approx 9.8 thin upright(m) slash upright(s)^2$).
    ])
  ],
)


= Why a root, of all things

== What actually pulls it back

#speaker-note[
  Ask where the string's pull goes before the components appear. Somebody will
  say "into the string", and that is exactly right: the part along the string
  is held, and only what is left over moves anything.
]

// The same function once per stage, this time painting with CeTZ instead of
// lilaq. `build` does not care which -- it hands out a question and takes back
// a drawing. The ceiling, the string and the bob carry no number and stand
// there from the start; the three things the class has to watch happen carry
// one each.
//
// An arrowhead is a filled shape, so its fill goes through `from` just as the
// stroke does. A head left in full colour would arrive a stage before its
// shaft, hanging in the air on its own.
//
// Everything follows from the angle and two lengths, so the drawing can be made
// larger without a coordinate having to be worked out by hand.
#let kraft-winkel = 32deg
#let faden = 1.95                 // the string
#let gewicht = 1.75               // m g, and the two parts to the same scale
#let bob = (faden * calc.sin(kraft-winkel), -faden * calc.cos(kraft-winkel))
#let quer = (bob.at(0) - gewicht * calc.sin(kraft-winkel) * calc.cos(kraft-winkel),
             bob.at(1) - gewicht * calc.sin(kraft-winkel) * calc.sin(kraft-winkel))
#let laengs = (bob.at(0) + gewicht * calc.cos(kraft-winkel) * calc.sin(kraft-winkel),
               bob.at(1) - gewicht * calc.cos(kraft-winkel) * calc.cos(kraft-winkel))
#let unten = (bob.at(0), bob.at(1) - gewicht)    // the tip of m g

#let kraefte(from) = cetz.canvas(length: 77pt, {
  import cetz.draw: *
  // No number: the pendulum itself is there from the first stage on.
  line((-1.1, 0), (1.1, 0), stroke: 1.4pt + p.ink)
  for i in range(0, 8) {
    line((-1.0 + i * 0.29, 0), (-1.15 + i * 0.29, 0.18), stroke: 0.8pt + hilfs)
  }
  line((0, 0), (0, -1.3),
       stroke: (paint: hilfs, thickness: 1pt, dash: "dashed"))
  line((0, 0), bob, stroke: 1.6pt + p.ink)
  circle((0, 0), radius: 0.06, fill: p.ink, stroke: none)
  circle(bob, radius: 0.17, fill: p.ink, stroke: none)

  // Stage 2: the angle. Everything the rest of the talk is about sits in it.
  arc((0, 0), start: -90deg, stop: -90deg + kraft-winkel, radius: 0.95,
      anchor: "origin", stroke: from(2, 1.8pt + modell))
  content((0.19, -0.70), from(2, text(fill: modell, size: gross, $theta$)))

  // Stage 3: the weight. It points down and knows nothing about the string.
  line(bob, unten, stroke: from(3, 2.4pt + messung),
       mark: from(3, (end: ">", fill: messung, stroke: messung)))
  content((unten.at(0), unten.at(1) - 0.05),
          from(3, text(fill: messung, size: gross, $m g$)), anchor: "north")

  // Stage 4: the same weight, split along the string and across it. Only the
  // part across it moves anything; the rest the string simply holds.
  //
  // Asked with one argument instead of two. `from(4, ...)` would have to be
  // written eight times here -- twice per arrow, once per dashed line, once
  // per label -- to say the one thing `from(4)` says once. The single-argument
  // form answers yes or no, and in CeTZ the answer goes to
  // `hide(…, bounds: true)`, which takes a whole group out of the picture and
  // keeps its measure, so all four stages still measure alike. It is also the
  // only form for what cannot be recoloured at all, a gradient for instance.
  let zerlegung = {
    line(bob, quer, stroke: 3pt + messung,
         mark: (end: ">", fill: messung, stroke: messung))
    line(bob, laengs, stroke: 1.6pt + hilfs,
         mark: (end: ">", fill: hilfs, stroke: hilfs))
    line(quer, unten,
         stroke: (paint: hilfs, thickness: 1pt, dash: "dashed"))
    line(laengs, unten,
         stroke: (paint: hilfs, thickness: 1pt, dash: "dashed"))
    content((quer.at(0) - 0.14, quer.at(1)), anchor: "east",
            align(right, text(size: klein, fill: messung)[
              #text(size: gross, $m g sin theta$) \ moves the bob]))
    content((laengs.at(0) + 0.16, laengs.at(1)), anchor: "west",
            text(size: klein, fill: hilfs)[
              #text(size: gross, $m g cos theta$) \ held by the string])
  }
  if from(4) { zerlegung } else { hide(zerlegung, bounds: true) }
})

#side-by-side(
  split: (200pt, 1fr),
  align: horizon,
  anim(at: 2)[One pendulum, one instant, and the only force that is doing
              anything.],
  align(center, build(kraefte, steps: 4, start: 3)),
)

== The three lengths that nearly agree

#speaker-note[
  Drawn at $40degree$ so the three are visibly apart. Say that out loud -- at
  the angle a real pendulum swings, this would be three lines lying on one
  another, which is the whole point and a useless picture.
]

// `enter: "draw"` sets a pen on a path and runs it from one end to the other.
// It is right here and wrong on the diagrams above: six strokes across three
// steps, whereas a lilaq diagram hands the pen 64 stroked paths -- grid,
// ticks, frame, marks -- which all set off at once and look like a wipe rather
// than like a drawing.
//
// Every stroked path of one element does set off together, and there is
// nothing to turn there. An order is therefore said rather than inherited:
// three layers, three steps, three `anim`s with an `at:` each. Inside a
// `place` the step cursor has no reliable order to run in, so the numbers are
// written out.
//
// The labels are text, and text has no outline to trace: Typst sets glyphs as
// filled shapes. They fade in while the lines draw themselves, which is what
// the manual promises and what it looks like when a hand labels a drawing.
#let einheit = 100pt
#let r = 3.2
#let winkel = 40deg
#let punkt = (r * calc.cos(winkel), r * calc.sin(winkel))
#let spitze = (r, r * calc.tan(winkel))

// One layer: a canvas of its own, on its own step, on top of the ones before
// it. The frame is drawn and immediately hidden -- without it each canvas
// would measure itself against its own ink, and the three would land in three
// different places.
#let lage(schritt, takt, tinte, dauer: 1000) = place(top + left,
  anim(at: schritt, enter: "draw", duration: dauer, easing: takt,
       cetz.canvas(length: einheit, {
         import cetz.draw: *
         hide(rect((-0.05, -0.1), (4.15, 2.9)), bounds: true)
         tinte
       })))

#let drei-laengen = box(width: 4.2 * einheit, height: 3.0 * einheit, {
  // Step 2, with the sentence beside it: the two arms of the angle. Two long straight lines, nothing else.
  lage(2, "standard", dauer: 900, {
    import cetz.draw: *
    line((0, 0), (3.4, 3.4 * calc.tan(winkel)), stroke: 1.6pt + p.ink)
    line((0, 0), (4.1, 0), stroke: 1.6pt + p.ink)
    arc((0, 0), start: 0deg, stop: winkel, radius: 0.62, anchor: "origin",
        stroke: 1.4pt + hilfs)
    content((0.84, 0.30), text(fill: hilfs, size: gross, $theta$))
  })
  // Step 3: the arc. One long curve, and on a unit radius it *is* the angle.
  // A slower, evenly paced curve, because a pen tracing an arc that speeds up
  // and slows down looks like a slip of the hand.
  lage(3, "in-out-cubic", dauer: 1200, {
    import cetz.draw: *
    arc((0, 0), start: 0deg, stop: winkel, radius: r, anchor: "origin",
        stroke: 3pt + modell)
    content((2.78, 0.95), text(fill: modell, size: 26pt, $theta$))
  })
  // Step 4: the two uprights. The short one is the sine, the tall one the
  // tangent, and the arc runs between them. `out-expo` starts fast and eases
  // out: both are drawn almost before the eye has left the arc.
  lage(4, "out-expo", dauer: 1000, {
    import cetz.draw: *
    line(punkt, (punkt.at(0), 0), stroke: 2.6pt + messung)
    line((r, 0), spitze, stroke: 2.6pt + messung)
    content((punkt.at(0) - 0.1, 0.92), text(fill: messung, size: gross, $sin theta$),
            anchor: "east")
    content((r + 0.1, 1.30), text(fill: messung, size: gross, $tan theta$),
            anchor: "west")
  })
})

#side-by-side(
  split: (4.2 * einheit, 1fr),
  gutter: 24pt,
  align: horizon,
  drei-laengen,
  [
    #anim(at: 2)[At $theta = 40degree$, drawn large: a height, an arc and a
                 tangent.]

    #anim(at: 5)[
      #statement(size: 1.25em, above: 0.2em, below: 0.3em)[
        $#text(messung)[$sin theta$] < #text(modell)[$theta$] < #text(messung)[$tan theta$]$
      ]
      #table(
        columns: (auto, 1fr, 1fr, 1fr),
        align: center,
        inset: (x: 3pt, y: 7pt),
        table.header([], [$sin theta$], [$theta$], [$tan theta$]),
        [$10degree$], [$0.1736$], [$0.1745$], [$0.1763$],
        [$5degree$], [$0.0872$], [$0.0873$], [$0.0875$],
      )
    ]
  ],
)

== From the triangle to the beat

#speaker-note[
  Do not read the last line as a formula to learn. Read it as: the mass has
  gone and the angle has gone, and what is left is a length and the Earth.
]

The force across the string is $m g sin theta$. For a small angle that is
$m g theta$, and $theta$ is the way out, $s$, over the length $L$:

// Two `alternatives` in step, both told to start on the same step: the
// equations in one place and the sentence that reads them in another. That is
// what actually happens between the two lines -- the answer stands where the
// question stood -- and it is also the only way two equations of this size and
// their reasons fit on one slide. `out-cubic` because the swap is the largest
// thing here and may take a moment more than the house curve gives it.
#alternatives(
  start: 2,
  align: center + horizon,
  easing: "out-cubic",
  statement(color: modell, size: 2em)[
    $ m a = - m g s / L $
  ],
  statement(color: messung, size: 2.3em)[
    $ T = 2 pi sqrt(L / g) $
  ],
)

#alternatives(
  start: 2,
  easing: "out-cubic",
  [The mass stands on both sides and cancels. What is left: the pull back is
   proportional to how far out you are.],
  [Its answer is a sine wave. No $m$, so the bolt and the rubber keep step. No
   $theta$, so the width of the swing hardly matters.],
)

== A swing is not a lift

#speaker-note[
  Let all three run twice before saying anything. The question to the room is
  which of them looks like something hanging on a string -- not which is
  quickest, they take exactly the same time.
]

// `easing` on three elements that are otherwise identical and enter on the
// same step, so the only difference an eye can find is the curve. A swing is
// slowest at the two turning points and quickest at the bottom, which is what
// an `in-out` curve does and what a straight one does not.
//
// Only the bob is tracked. The rail stays where it is, so there is something
// standing still to see the movement against. The curve above it is the same
// `easing` as a graph, way against time: what the bob shows in 1400 ms stays
// there to be read.
#let kurven = (
  "linear": x => x,
  "in-out-quad": x => if x < 0.5 { 2 * x * x } else { 1 - 2 * (1 - x) * (1 - x) },
  "in-out-expo": x => if x <= 0 { 0 } else if x >= 1 { 1 }
    else if x < 0.5 { calc.pow(2, 20 * x - 10) / 2 }
    else { 1 - calc.pow(2, 10 - 20 * x) / 2 },
)
#let takt(kurve, farbe, titel, erklaerung) = card(title: raw(kurve), color: farbe, {
  cetz.canvas(length: 1pt, {
    import cetz.draw: *
    line((0, 100), (0, 0), (196, 0), stroke: 1pt + hilfs)
    line(..range(0, 61).map(i => (i / 60 * 196, 96 * kurven.at(kurve)(i / 60))),
         stroke: 3pt + farbe)
    content((4, 100), text(size: 15pt, fill: hilfs)[way], anchor: "north-west")
    content((196, 4), text(size: 15pt, fill: hilfs)[time], anchor: "south-east")
  })
  block(above: 14pt, below: 14pt, width: 100%, height: 22pt, {
    place(left + horizon, line(length: 100%, stroke: 1pt + hilfs))
    place(center + horizon, anim(at: 2, enter: "fade-right", duration: 1400,
                                 easing: kurve,
                                 circle(radius: 10pt, fill: farbe,
                                        stroke: none)))
  })
  [*#titel* \ #erklaerung]
})

#grid(
  columns: (1fr,) * 3,
  column-gutter: 14pt,
  takt("linear", hilfs, [A lift], [even from end to end]),
  takt("in-out-quad", modell, [A pendulum], [slow, quick, slow]),
  takt("in-out-expo", messung, [A door on a spring], [nothing, then all at once]),
)

#anim(at: 3, enter: "fade-up", align(center)[
  The same distance, the same $1400$ ms. Only the pacing differs.
])


= The metre that almost was

== Ninety-nine point four

#speaker-note[
  Give them the arithmetic to do, not the answer. $T = 2$ seconds, so
  $L = g T^2 slash 4 pi^2$. A calculator and twenty seconds.
]

A clock wants one second out and one second back, so $T = 2$ s. Turn the formula
round:

#pause

#statement[
  $ L = (g T^2) / (4 pi^2) = (9.81 dot 4) / (4 pi^2) $
]

// `out-back` overshoots its target and swings back into it. On a plain fade
// the browser clips whatever runs past 1 and nothing of the overshoot shows;
// on `rise`, which travels, it is the point. A result may arrive with a
// bounce once, on the slide where the talk turns.
#anim(at: 3, enter: "rise", easing: "out-back", duration: 700,
      statement(color: messung, size: 2.2em)[
  $ L = 0.994 thin upright(m) $
])

#anim(at: 4, enter: "fade-up", align(center)[
  Six millimetres short of a metre. Nobody arranged that.
])

== Two proposals, 1791

#speaker-note[
  The commission was Borda, Lagrange, Laplace, Monge and Condorcet. Worth
  naming: this was not a committee dodging a decision, it was five people who
  knew exactly what they were giving up.
]

// Each proposal with its own length drawn in one and the same colour: a string
// here, a quarter of the Earth there.
#let bild-pendel = cetz.canvas(length: 1pt, {
  import cetz.draw: *
  line((-34, 0), (34, 0), stroke: 1.4pt + p.ink)
  for i in range(0, 6) {
    line((-28 + i * 12, 0), (-34 + i * 12, 8), stroke: 0.8pt + hilfs)
  }
  line((0, 0), (0, -108), stroke: 3pt + messung)
  circle((0, -116), radius: 9, fill: p.ink, stroke: none)
  content((8, -56), text(size: klein, fill: messung)[1 m], anchor: "west")
})
#let bild-erde = cetz.canvas(length: 1pt, {
  import cetz.draw: *
  circle((0, 0), radius: 56, stroke: 1.4pt + p.ink)
  line((-56, 0), (56, 0), stroke: (paint: hilfs, thickness: 1pt, dash: "dashed"))
  arc((0, 0), start: 0deg, stop: 90deg, radius: 56, anchor: "origin",
      stroke: 4pt + messung)
  circle((0, 56), radius: 4, fill: p.ink, stroke: none)
  content((0, 61), text(size: klein)[pole], anchor: "south")
  content((0, -4), text(size: klein)[equator], anchor: "north")
})
#let vorschlag(bild, breite, satz) = grid(
  columns: (breite, 1fr), column-gutter: 14pt, align: (center + horizon, horizon),
  bild, satz,
)

#side-by-side(
  split: (1fr, 1fr),
  align: top,
  card(title: [Talleyrand, March 1790], color: hilfs, vorschlag(bild-pendel, 78pt)[
    A pendulum that beats seconds, at $45degree$ latitude.

    Anyone with a string and a clock can rebuild it.
  ]),
  card(title: [The Académie, 19 March 1791], vorschlag(bild-erde, 118pt)[
    The quarter meridian, divided by ten million.

    Seven years of surveying.
  ]),
)

#pause

#callout(title: [Why the harder one won])[
  A pendulum borrows the second, and it borrows $g$.
]

== The reason it lost

#speaker-note[
  This is the slide the whole talk was built to reach. Five millimetres is not
  a rounding error in a definition; it is the definition failing to be one.
]

#anim[The same seconds pendulum in three places. The scale starts at $0.988$ m:
      the whole rail is twelve millimetres.]

// The last drawing, and a `build` again rather than a pen:
// three filled bars have no outline to trace, and a chart that grows a bar at
// a time is exactly what stages are for. The rail and the hairline at its
// right end carry no number, so they stand there from the start and every bar
// is seen falling short of the metre.
//
// The scale is cut off at 0.988 and says so in the line above. Drawn from
// zero, the three bars would be the same bar: the difference the whole talk
// is about is five parts in a thousand.
#let von = 0.988
#let voll = 480pt
#let dicke = 36pt
#let balken(from, nummer, ort, wert, zahl, farbe) = grid(
  columns: (100pt, voll, 1fr),
  column-gutter: 14pt,
  align: horizon,
  align(right, from(nummer, ort)),
  box(width: voll, height: dicke, {
    place(left + horizon, line(length: 100%, stroke: 1pt + p.border))
    place(left + horizon,
          rect(width: voll * (wert - von) / (1 - von), height: dicke,
               fill: from(nummer, farbe), stroke: none))
    place(left + horizon, dx: voll,
          line(angle: 90deg, length: dicke, stroke: 2.4pt + p.ink))
  }),
  // Written out and not computed from the number beside it: Typst drops a
  // trailing zero, and 0.99390 would read as 0.9939 in a column whose whole
  // point is the fifth decimal place.
  from(nummer, text(fill: farbe, weight: "bold", zahl)),
)

#build(from => stack(spacing: 14pt,
  balken(from, 1, [equator], 0.99095, [0.99095 m], modell),
  balken(from, 2, [Paris], 0.99390, [0.99390 m], messung),
  balken(from, 3, [the pole], 0.99621, [0.99621 m], modell),
  // The hairline at the right end is the metre, and it says so.
  h(114pt + voll - 24pt) + text(size: klein)[1 metre],
), steps: 3)

#anim[Five millimetres from equator to pole. A definition that changes when you
      carry it north is not a definition.]

== What the pendulum kept

#speaker-note[
  End here. The last line is the one to leave in the room, and it is not a
  formula.
]

#stagger(easing: "out-quad", start: 2)[
  - The metre went to the meridian, and in 1983 to the speed of light. No string
    anywhere in the chain.
  - Turned round, $T = 2 pi sqrt(L slash g)$ gives $g$. For two hundred years
    that is how the shape of the Earth was measured.
  - No $m$, no $theta$: a clock that does not care what it is made of.
]

#anim(at: 5, enter: "scale", easing: "out-expo",
      statement(color: modell)[
  It did not become the metre. It became the clock that measured everything
  else.
])

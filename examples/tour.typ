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

#import "@preview/typstage:0.6.0": *

// Two meaning colours, declared once here and passed in wherever they are
// needed. This deck's theme keeps none of its own. `live` marks the parts of a
// slide that actually move, so even a still screenshot says which half of the
// slide is alive; `done` is its counterpart on the bridged lamp.
#let t = themes.default + palettes.textbook
#let live = t.accent
#let done = rgb("#3f7d3a")

#show: presentation.with(
  theme: t,
  title: [A Tour of typstage],
  subtitle: [Every function once, and what it is for],
  author: [typstage #runtime-version],
  date: [21 September 2026],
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
  style: it => { set par(justify: false); it },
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
  // deck's own words: the default word and the slide it leads to. In white,
  // because the theme sets it in the accent and this deck's accent is blue on
  // a red section ground; the slide about `section-back` prints both numbers.
  section-back: back => text(fill: white)[#back.word · slide #back.contents.number],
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

#contents(highlight: true)

#v(1fr)

= What this is

== One source, three outputs

#speaker-note[
  Don't go into the mechanics here. This slide says what comes out of the box;
  how it is made is the next one.
]

#v(1fr)

// `align: top` rather than the default `horizon`: two boxes of unequal height
// would otherwise hang from their middles and their title bars would not line
// up, which reads as a mistake.
#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [What goes in])[
    One `.typ` file. Headings cut it into slides: `=` opens a section, `==` a
    slide, a bare `==` one with no title bar.
  ],
  callout(title: [What comes out])[
    An animated talk as a single HTML file, a slide deck as PDF (one page per
    slide, or with `pages: "step"` one per step), and with `handout: 3` a
    handout with room to write.
  ],
)

#anim([The HTML carries the slides; linked videos and web embeds load separately.],
      at: 2, enter: "fade-up")

#v(1fr)

== Typst sets, the browser moves

#v(1fr)

#statement(size: 1.3em)[
  Every slide is typeset by Typst and embedded as SVG.
]

// Three steps, each a consequence of the one above it. Shown at once they would
// be three claims competing for the same glance.
#anim([The arrangement is therefore the same as in the PDF, down to the point.
       Motion happens afterwards, and only to what asked for it.],
      at: "2-", enter: "fade-up")

#anim(callout(title: [Which is why the style hook exists])[
  A moving element is typeset a second time, in a frame of its own, and that
  frame does not see the document's `#set` rules. Everything beyond size,
  colour, font, style, alignment and language belongs in `style:`.
], at: "3-", enter: "fade-up")

#v(1fr)

== Two ways to write a deck

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [As headings])[
    #text(size: 0.72em, raw(lang: "typ",
      "#show: presentation.with(title: [My talk])\n\n= A section\n== A slide\nOne point.\n#pause\nAnd another."))

    The way for talks that are written by hand. This deck uses it.
  ],
  card(title: [As arguments])[
    #text(size: 0.72em, raw(lang: "typ",
      "#presentation(\n  title-slide(title: [My talk]),\n  section([A section]),\n  slide(title: [A slide],\n        note: [Say this])[One point.],\n)"))

    The way for computed talks -- slides out of a loop.
    `theme-night.typ` next door does it that way.
  ],
)

#anim([Pick one and stay with it. In the heading form, `speaker-note[…]` does
       what `note:` does in the call.], at: 2, enter: "fade-up")

#v(1fr)

= Revealing

== anim: one piece, one step

// The zoom is the loudest transition in the set, and it is used exactly once:
// here, where the talk stops describing the deck and starts describing the
// steps inside a slide.
#transition("zoom")

#v(1fr)

#stagger(
  card(title: [at: auto])[The next free step, starting at 2 even for the first
    element. Use explicit `at: 1` to show it immediately. Consecutive reveals number
    themselves, so nothing has to be renumbered when one is inserted.],
  card(title: [at: 3, the same as at: 3-])[A bare number means "from here
    on". Both are one selection, written two ways.],
)

// This line is the demonstration: it stands on step 1, goes away on step 2 and
// comes back on step 3. Spelled out it would need a sentence; shown it needs
// none.
#anim([And `at: "1,3"` means: here, gone, here again.],
      at: "1,3", enter: "fade-left")

#v(1fr)

== stagger: several things, one after another

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  stagger[
    - Written as a list. One step per point.
    - `stagger` sets the bullets itself.
    - Left to the list, they would stand there before their point arrives.
  ],
  stagger(
    card(title: [As blocks])[Instead of a list, any pieces at all.],
    card(title: [stride: 0])[All on the same step, spread only by `stagger:` in
      milliseconds, a wave instead of a sequence.],
  ),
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
  split: (1fr, 1fr), align: horizon,
  build(from => {
    let w = 260pt
    let h = 150pt
    let a = (24pt, h - 24pt)
    let b = (w - 24pt, h - 24pt)
    let c = (w - 24pt, 26pt)
    box(width: w, height: h, {
      place(line(start: a, end: b, stroke: 3pt + t.muted))
      place(line(start: b, end: c, stroke: from(2, 3pt + t.muted)))
      place(line(start: a, end: c, stroke: from(3, 3.5pt + live)))
      place(dx: 74pt, dy: 44pt, from(3, text(size: 0.8em, fill: live)[c]))
    })
  }, steps: 3),
  stagger[
    - `steps` is said, not guessed: what the drawing does with its question is
      nobody's business from outside.
    - Exactly one stage is drawn at a time. Three layers stacked would paint
      the same axes and labels three times over, and the ink adds up.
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

#v(1fr)

#side-by-side(
  split: (1.15fr, 1fr), align: top,
  cue("reading")[
    - Where the curve crosses zero.
    - Where it turns.
    - Where it is steepest.
  ],
  stagger[
    - Unset, the points keep their reading order, so a late one does not push
      the others down when it arrives.
    - `cue-layer` hangs a sentence, a formula or a drawing on one of the
      points. It shares that point's step, wherever the room puts it.
  ],
)

// The layer belongs to the second point and rides along with it. The group has
// to stand before its layers in the source, because a layer looks up which
// step its point was given.
#cue-layer("reading", 2,
  align(center, text(size: 0.9em, fill: live)[
    The turning point is the one they name first.
  ]))

#v(1fr)

== pause: for slides that simply unfold

// Long enough to fill its own height, so no centring pair here. A single
// `#v(1fr)` would push the whole body to the bottom rather than centre it.
No `anim`, no step numbers: everything after a `#pause` arrives one step later.
This slide holds two of them, and you have just crossed the first.

#pause

#callout(title: [Where it does not reach])[
  `#pause` is read at the top level of a slide body. Inside a grid cell or a
  table the content is a field of an element, not part of the body. There it is
  not seen, and `anim` has to do the work.
]

#pause

That is the whole of it: two markers, three steps, and not a number anywhere.
For anything finer (a piece that comes back later, two that arrive together),
reach for `anim`.

== alternatives: one place, changing content

#v(1fr)

// Three versions in the same box, each replacing the one before. The box is as
// large as the largest of them, so nothing around it jumps, which is the whole
// reason to reach for this instead of three separate `anim`s.
#alternatives(
  card(title: [First version])[One replaces the one before it, in exactly the
    same place. Nothing around it moves, because the space reserved is that of
    the largest version.],
  card(title: [Second version])[For the same statement in several passes, or
    for a drawing that changes step by step while its caption stays put.],
  card(title: [Third version])[`inline: true` turns the whole thing into a
    change in the middle of a running line.],
)

#anim([Three cards, one place. Only the last one reaches the PDF. Printed, all
       three would lie on top of one another.], at: 4, enter: "fade-up")

#v(1fr)

= Moving

== morph: the same thing, in a new place

#speaker-note[
  Actually page forward here. A still frame shows nothing at all of what this
  slide is about.
]

#v(1fr)

#statement(size: 1.4em, color: live)[
  #morph(<identity>, $ e^(i pi) + 1 = 0 $)
]

#anim([The same formula stands on the next slide once more. It does not appear
       there anew. It flies across and grows on the way, and the flight is what
       says "this is that formula, not a second one".],
      at: "2-", enter: "fade-up")

#anim([Source and target have to sit on *adjacent* slides; the flight is made
       out of the change between exactly two. Longer chains are built link by
       link.], at: "3-", enter: "fade-up")

#v(1fr)

==

// A morph and a moving stage would fight each other, so the runtime cross-fades
// wherever a morph meets a slide change, whatever the transition says. The
// "fade" here only makes that explicit for whoever reads the source.
#transition("fade")

#v(1fr)

#align(center, morph(<identity>, text(size: 2.4em, fill: live)[$ e^(i pi) + 1 = 0 $]))

#v(1fr)

#anim(align(center, block(width: 64%,
  text(size: 0.9em, fill: t.muted)[
    Whatever transition a slide asks for, a morph overrides it with a
    cross-fade: otherwise the flight would ride on a moving stage.
  ])), at: "2-", enter: "fade")

#v(0.5fr)

== pin: when the shape is not enough

#transition("push")

#v(1fr)

Glyphs are paired by their outline, and where that is ambiguous, by proximity.
Usually that is right. Where it is not (because the same letter occurs twice
and the wrong two find each other), the piece gets a name instead.

#statement(size: 1.4em)[
  #morph(<sum>, $ #pin("a", $a$) + #pin("b", $b$) = c $)
]

#anim([On the next slide the same equation is solved for #box($c$). Watch the
       two named terms swap sides: pinned, they take the long way round instead
       of the short one.], at: "2-", enter: "fade-up")

#v(1fr)

==

#transition("cover")

#v(1fr)

#align(center, morph(<sum>, text(size: 2em)[$ c = #pin("b", $b$) + #pin("a", $a$) $]))

#v(1fr)

#anim(align(center, block(width: 64%,
  text(size: 0.9em, fill: t.muted)[
    Without the pins both letters would find the nearest matching outline and
    quietly stay where they were.
  ])), at: "2-", enter: "fade")

// What a name is worth beyond the pairing, and the one number behind it. A
// formula of more than 120 glyphs moves as one block -- per glyph it would
// read as a swarm, and every glyph costs two ghosts -- but the named pieces
// travel even there. The listing is quoted and not set: this deck's longest
// formula has 48 glyphs, so the number would have nothing to do here.
#anim(align(center, block(width: 78%, {
  set text(size: 0.78em, fill: t.muted)
  [A name also outlasts length: above 120 glyphs a formula moves as one block,
   and the pinned pieces still fly. A deck of long formulas raises the limit:]
  v(0.4em)
  text(size: 0.92em, raw(lang: "typ",
    "#show: presentation.with(morph: (glyph-limit: 400))"))
})), at: "3-", enter: "fade")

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
  text(size: 0.78em, raw(was))
  linebreak()
  text(size: 0.72em, fill: t.muted, satz)
  v(10pt)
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
    split: (1.3fr, 1fr), align: top,
    {
      ueber("stagger(morph: \"rewrite\")", [every line stays])
      // Etwas kleiner als der Fließtext: die längste Zeile stieß sonst an den
      // Rand der Spalte.
      set text(size: 0.9em)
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
          place(top + left, dx: breit + 112pt,
                dy: (nr - 2) * (zh + luft) + zh / 2 - 8pt,
                stagger-layer("rewrite", nr,
                              text(size: 0.78em, fill: t.muted, was)))
        }
      })
    },
    {
      ueber("alternatives(morph: true)", [one place])
      // Das `align(center, …)` gehört um den ganzen Aufruf: `alternatives`
      // baut einen Kasten so breit wie seine breiteste Fassung, und der stand
      // sonst linksbündig unter einer mittigen Überschrift.
      align(center, alternatives(morph: true, start: 1, align: center + top,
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
      ))
    },
  )
}

#anim(align(center, text(size: 0.8em, fill: t.muted)[
  Both are `morph` calls of one name with ranges that do not overlap, written
  out for you.
]), at: "6-", enter: "fade")

#v(0.2fr)

== camera: closer, and back out again

// The camera aims at a `pin` and at nothing else -- the same named piece the
// magic move uses, so a slide that already names its parts adds nothing but
// the aim. No coordinates, no counting: a pin's marker is the rectangle the
// runtime measures anyway.
#v(1fr)

#statement(size: 1.3em)[
  $ nabla times bold(E) = - #pin(<detail>, $(partial bold(B)) / (partial t)$) $
]

#anim([One of Maxwell's four. What the law actually claims sits in the term on
       the right, and that term is the smallest thing on the slide.],
      at: "2-", enter: "fade-up")

// `at: "3"` in quotes is one step closed: in on three, out again on four.
// 110pt of margin, not the default 16: the term is about 60pt wide, and with
// a narrow margin the crop came out at six times the size -- a screenful of
// one fraction, with nothing around it to say where on the slide it sat.
// A bare `at: 3` would hold the crop to the end of the slide. Coming back out
// is a keypress like any other, so it is counted like one and shows up in
// `info().step.total`.
#camera(<detail>, at: "3", margin: 110pt)

#anim([`margin` is how much of the slide stays around the detail, measured on
       the unzoomed slide. On paper there is no camera at all: the page is set
       whole, and the step is still counted, so the handout's footer names the
       same number as the talk.], at: "4-", enter: "fade-up")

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
#let tangent(x0) = {
  let w = 300pt
  let h = 176pt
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
               stroke: 1pt + t.border))
    place(curve(stroke: 2.5pt + t.muted, curve.move(bogen.first()),
                ..bogen.slice(1).map(curve.line)))
    place(line(start: (px(-2.2), py(tang(-2.2))), end: (px(2.2), py(tang(2.2))),
               stroke: 3pt + live))
    place(dx: px(x0) - 5pt, dy: py(f(x0)) - 5pt,
          circle(radius: 5pt, fill: live, stroke: none))
  })
}

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  // Three stops are two steps: the first is there as soon as the scene
  // appears, every further one costs a keypress. `tween` is the number of
  // frames *between* two stops, so this scene is 3 stops plus 2 times 8.
  scene("tangent", tangent, stops: (-1.7, 0, 1.7), tween: 8,
        width: 300pt, height: 176pt),
  stagger[
    - A stop may be a tuple, and the drawing then takes that many arguments.
      Unlike in manim, two trackers cannot move independently -- everything
      travels together.
    - `duration` is the time of one pull from stop to stop, not of the
      entrance -- the same separation `morph` draws.
  ],
)

// A layer belongs to one stop and shares its step. The scene has to stand
// before it in the source.
#scene-layer("tangent", 2,
  align(center, text(size: 0.9em, fill: live)[
    At the vertex the slope is zero, and only the line moved.
  ]))

#v(1fr)

= Blocks and media

== The five layouts

#v(1fr)

// `tiles` numbers its own reveals: one tile per step, without a hand-counted
// `at:` on each. The last two arrive together, as one `side-by-side`, which is
// why they are a separate `anim` and not two more tiles.
#tiles(
  columns: (1fr, 1fr, 1fr),
  card(number: 1, title: [card])[A named box. `number:` puts a numbered disc in
    front of the text.],
  card(number: 2, title: [callout])[The one that has to stick, with the bar down
    its left side.],
  card(number: 3, title: [side-by-side])[Columns; `split:` gives the widths.],
)

#anim(side-by-side(
  split: (1fr, 1fr), gutter: 24pt, align: top,
  card(number: 4, title: [statement])[One large line in the middle of the slide,
    while this very slide is using `tiles` and `side-by-side` at once.],
  card(number: 5, title: [tiles])[A grid that staggers itself: one tile per
    step, with no numbering by hand.],
), at: "4-", enter: "rise", exit: "fade")

#v(1fr)

// The drawing function gets a name of its own so `still:` can call it a second
// time, for the single frame that goes into the PDF.
#let wave(anteil) = {
  // `anteil` runs from 0 to 1, and Typst renders every frame separately. Here
  // a curve grows from left to right, so the picture shows that it is being
  // *drawn* rather than merely moved. Not called `t`: that name belongs to the
  // deck's colour world at the top of this file.
  let w = 340pt
  let h = 190pt
  let n = 60
  // `calc.round` returns a float; `range` wants an integer.
  let upto = calc.max(1, int(calc.round(n * anteil)))
  let points = range(upto + 1).map(i => (
    i / n * w,
    h / 2 - 54pt * calc.sin(i / n * 3 * calc.pi),
  ))
  box(width: w, height: h, clip: true, {
    place(rect(width: w, height: h, fill: t.surface, stroke: none))
    place(curve(
      stroke: 4pt + live,
      curve.move(points.first()),
      ..points.slice(1).map(p => curve.line(p)),
    ))
    place(dx: points.last().at(0) - 6pt, dy: points.last().at(1) - 6pt,
          circle(radius: 6pt, fill: live, stroke: none))
  })
}

== fit: for the block whose size the deck does not choose

// A wide table, a generated diagram, a list that came out of a data file:
// without `fit` such a block runs over the edge of the slide. In the PDF it is
// still to be seen standing there; in the browser the slide sits in a frame of
// fixed size and whatever reaches past it is simply cut away.
//
// `wrap: false` because this is a table. A paragraph or a list is offered the
// full width first and breaks into it instead of shrinking -- but anything
// that lays itself out in columns would rearrange its own columns, and that
// changes the picture rather than its size.
#let messreihe = {
  // Achtzehn Spalten. Gemessen in dieser Präsentation ist die Tabelle 936,8
  // Punkte breit, die Folie gibt zwischen ihren Rändern 777,9 her -- `fit`
  // staucht sie also auf gut vier Fünftel. Die Zahl der Spalten kommt aus der
  // Messreihe und nicht aus dem Entwurf der Folie, und das ist der Fall, für
  // den es `fit` gibt.
  let werte = (0.42, 1.08, 1.97, 3.12, 4.31, 5.24, 5.83, 6.11, 6.24, 6.29,
               6.31, 6.32, 6.32, 6.33, 6.33, 6.33, 6.33, 6.33)
  table(
    columns: werte.len() + 1,
    stroke: 0.5pt + t.border,
    inset: 7pt,
    align: right,
    table.header([*t* / s], ..range(1, werte.len() + 1).map(i => [#(i * 5)])),
    [*U* / V], ..werte.map(v => [#v]),
  )
}

#v(1fr)

#fit(wrap: false, messreihe)

#v(0.6fr)

#stagger[
  - Measured against the place it stands in and scaled geometrically, so it
    keeps its proportions and what stands around it counts with the new size.
    No factor is given by hand.
  - It only shrinks. `grow: true` also blows up a block that is smaller than
    its place, for the one large number meant to fill the slide.
]

#anim(text(size: 0.85em, fill: t.muted)[
  Eighteen columns at their natural size are wider than this slide. Nothing in
  the source says by how much they had to give.
], at: "3-", enter: "fade")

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
  #place(bottom + left, dx: 40pt, dy: -36pt, anim(at: 2, enter: "fade-up",
    block(width: 330pt, callout(title: [Tracked inside])[
      #set text(size: 0.8em)
      An `anim` in the picture lands on the canvas, as a `morph` would.
    ])))
]

#v(1fr)

#align(end, block(width: 380pt, align(start, card(title: [Edge to edge])[
  #set text(size: 0.8em)
  The picture reaches all four edges of the slide. The title and this card lie
  on top of it, and the slide carries no number and no bar.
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

#statement(size: 1.3em)[This slide has no title.]

#v(0.5fr)

#side-by-side(
  split: (1fr, 1.25fr), align: top,
  card(title: [The call])[
    #text(size: 0.72em, raw(lang: "typ",
      "==\nNo title, so no band.\n\n== $a^2 + b^2 = c^2$\nA formula is a title."))
  ],
  stagger[
    - No title band. Where a theme runs a header, as `themes.lesson` does,
      number, section and hairline go too, and the body takes their height.
    - Footer and progress bar stay. `bleed` takes those too.
    - A title is empty when it draws nothing. A formula or a logo in a `box`
      draws, and is a title.
  ],
)

#v(1fr)

== Video and flipbook

// Vertically centred: both boxes are shorter than the body, and pinned to the
// top they would leave the lower half of the slide empty.
#v(1fr)

#side-by-side(
  split: (1fr, 1fr),
  // `poster` is what stands there while nothing is playing, and in the PDF,
  // where nothing can play at all. Without it that box would be empty on paper.
  // The size is exactly the clip's aspect ratio (1280×720): both the browser and
  // the PDF fill the box and crop for it, so any other ratio would cut something
  // off the sides.
  video("demo.mp4", width: 340pt, height: 191pt, muted: true, loop: true,
        start: 0.5, end: 2.5,
        controls: false, radius: 6pt, poster: image("demo-poster.png")),
  flipbook(
    wave,
    frames: 30, fps: 24, width: 340pt, height: 190pt, pingpong: true,
    // On paper there is no motion, so one frame has to do. `auto` would take
    // the first: here a dot at the left edge. `still` puts the finished curve
    // there instead.
    still: wave(1.0),
  ),
)

#anim([A video on the left, a flipbook on the right: drawn frame by frame by
       Typst, played back by the browser. Thirty frames are thirty layouts and
       thirty SVG trees in the file: worth it only where a still would not do.],
      at: "2-", enter: "fade-up")

#v(1fr)

== enter: "draw": the same gesture, one layout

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
#let feld = (340pt, 190pt)

#let grundlinie = {
  let (w, h) = feld
  line(start: (0pt, h / 2), end: (w, h / 2), stroke: 2pt + t.muted)
}

#let welle = {
  let (w, h) = feld
  let punkte = range(0, 121).map(i => (
    i / 120 * w,
    h / 2 - 54pt * calc.sin(i / 120 * 3 * calc.pi),
  ))
  curve(stroke: 4pt + live, curve.move(punkte.first()),
        ..punkte.slice(1).map(curve.line))
}

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: horizon,
  box(width: feld.first(), height: feld.last(), {
    place(anim(grundlinie, at: "2-", enter: "draw", duration: 900))
    place(anim(welle, at: "3-", enter: "draw", duration: 1400))
  }),
  stagger[
    - The same curve as next door, out of one layout instead of thirty.
    - Only strokes are traced. A glyph is a filled shape with no length to
      travel along, so text fades -- over exactly the drawing time.
    - An element with no stroke at all says so in the console, once.
  ],
)

#v(1fr)

== textbox: write on the slide during the talk

What does the room say? Click into the box and type: headings, *bold*, _italic_
and lists in plain Markdown. Esc leaves it again.

// What could stand here goes along with the box and is seen in the speaker view
// only, behind the button "Solution".
#textbox("room", height: 1fr, solution: [
  - Everybody has written one line before anybody speaks.
  - If nothing comes: "What would you try first?"
], default: ```md
## Ideas
- Click here
- **Type** along
```)
#v(14pt)

== ink-area: paper on the slide

Draw with the pen of the speaker view. What stands on an area belongs to it: it
travels with a camera, and an area of the same name shows it again elsewhere.

// Named, so that a class finds its drawing again after this slide was edited.
#side-by-side(
  split: (1.4fr, 1fr), align: top,
  ink-area("parabola", grid: (x: (-4, 4), y: (-2, 3)), height: 190pt,
    solution: [Vertex $S(1|-2)$, zeros where $(x - 1)^2 = 2$.]),
  ink-area("working", grid: "squares", height: 190pt),
)

Sketch $f(x) = (x - 1)^2 - 2$ on the left, work it out on the right. For anything
else `⇧B` lays an empty board over the slide.
#v(14pt)

== gap: left open until the class has said it

// The first two are revealed by a tap, on the slide or by their number in the
// speaker view. The third comes with the arrow key as well, on a step of its own.
// The last one has no answer: a tap opens it for typing.
#v(1fr)
#side-by-side(
  split: (1.7fr, 1fr), align: horizon,
  [
    Half of $6$ is #gap[3], and so

    $ x^2 + 6x + #gap[$9$] = (x + 3)^2 $

    The square is complete with #gap("square", reveal: auto)[$(b\/2)^2$].

    An example of your own: #gap("own", width: 7em)
  ],
  align(center, table(
    columns: 4, inset: 9pt, stroke: 0.6pt + t.border,
    [$b$], [$2$], [$6$], [$10$],
    [$(b\/2)^2$], [$1$], [$9$], gap[$25$],
  )),
)
#v(1fr)

The finger reveals, the stylus writes into the gap. On paper it stays empty.
#v(14pt)

== collection: values the class calls out

// One collection, two views of it. The speaker types the numbers in the speaker
// view ("Values" in the bar) and shows them with "Result".
#speaker-note[
  Ask for a guess before "Result". One group alone looks unfair; let the
  sample grow under "Details".
]

#let dice = collection("Dice", fields: range(1, 7), groups: 6, total: 80)

80 throws per group. Until the result is shown, the room sees who has finished
and no number.

#side-by-side(
  align: top,
  data-table(dice, height: 250pt),
  bar-chart(dice, percent: true, reference: 1/6, height: 250pt),
)
#v(14pt)

== Result: covered first, then for everyone

// The slide before is live, and so it is empty until somebody types: a
// collection takes no starting values. What a filled one looks like stands here
// as pictures, taken from a lesson made up for them; `medien/PROVENANCE.md` says
// how. On the left the desk while group 5 is being entered. On the right the
// room at the same moment, and one step later, after "Result".
//
// Paper shows the last version alone. The covered room is not lost there: the
// slide copy on the left carries the same ticks.
//
// A hairline round the pictures of the room: white on white they would look
// like a part of this slide.
#let aufnahme(datei, was) = block(stroke: 0.75pt + t.border,
  image(datei, width: 100%, alt: was))

#speaker-note[
  Two pictures of one lesson, nothing on this slide can be typed into. The live
  one is the slide before.
]

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), gutter: 20pt, align: top,
  {
    set block(spacing: 0pt)
    set par(spacing: 0pt)
    image("medien/pult-values.png", width: 100%,
      alt: "The speaker view: the slide with ticks, beside it the typed numbers of five groups.")
    v(10pt)
    align(center, text(size: 0.72em, fill: t.muted)[The desk: "Values", group 5 being typed in])
  },
  {
    set block(spacing: 0pt)
    set par(spacing: 0pt)
    alternatives(start: 1,
      aufnahme("medien/pult-values-room.png",
        "The room: a tick per number and 4 of 6, no value."),
      aufnahme("medien/pult-result-bars.png",
        "The room after Result: the table with sums and the bar chart in percent."),
    )
    v(10pt)
    align(center, alternatives(align: center,
      text(size: 0.72em, fill: t.muted)[The room: who has finished, and no number],
      text(size: 0.72em, fill: t.muted)[The room after "Result"], start: 1))
    v(20pt)
    anim(text(size: 0.8em)[
      Under "Details" the sample grows group by group, and a second press on
      "Result" covers it all again.
    ], at: "2-", enter: "fade-up")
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

Draw a guess first, then measure. "Line" under "Details" adds the best fit.

#side-by-side(
  align: top,
  data-table(ohm, rows: 6, height: 260pt),
  scatter-chart(ohm, fit: "proportional", height: 260pt),
)
#v(14pt)

== The same kind of chart, once it is filled

// Again a picture, for the same reason: another series, a spring instead of a
// resistor, out of the same made-up lesson.
#v(1fr)

#side-by-side(
  split: (1.45fr, 1fr), align: horizon,
  aufnahme("medien/pult-result-line.png",
    "Five measurements of a spring as a table and as points, with the line s = 2.90 F."),
  text(size: 0.8em, stagger[
    - `fit: "proportional"` is the line through the origin. It waits for
      "Line" under "Details".
    - A slip? Tap the line on the sheet, then "counts": the point leaves chart
      and line but stays stored.
    - "Save as CSV" takes all of it along. Reading a CSV file in is left to the
      optional Mac app.
  ]),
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
#side-by-side(split: (2.6fr, 1fr), align: horizon,
  model("engine", engine, height: 230pt, motion: motion,
    state: (running: 0),
    labels: ((name: "piston", text: "piston", at: (120pt, 20pt), target: (-4, 0.2)),),
    steps: (
      (2, (running: 1)),
      (3, (view: 1, camera: (-7, -1, -2.8, 1), visible: ("piston",))),
    )),
  model-still(engine, view: 1, height: 90pt))

The shapes are Typst, the motion is twelve lines of JavaScript. Set the same
model on the next slide and it runs on from where it stood.

== YouTube: control the video from the presenter

#speaker-note[
  This example needs internet and HTTP(S), as on the gallery website.
  Open the presenter with `n`. Its media button and timeline control the stage;
  the preview follows muted. Try `k`, then `l` and `j`. If the browser blocks
  playback, click Play once on the stage. Page away: the video pauses.
  This clip repeats seconds 30–75. Audio and video use the same
  `start`, `end` and `loop` parameters. The timeline stays inside the clip.
]

#v(1fr)
#side-by-side(
  split: (1.4fr, 1fr), align: horizon,
  embed(url: "https://www.youtube.com/embed/M7lc1UVf-VE",
    start: 30, end: 75, loop: true,
    width: 100%, height: 250pt,
    fallback: [YouTube IFrame API demonstration]),
  [
    *One set of controls for the room.*

    `k` plays or pauses. `j` / `l` seek ten seconds back or forward.

    `start: 30, end: 75, loop: true` repeats just this segment.

    The presenter preview stays muted.
  ],
)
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
  + "#p{width:3.4em;height:3.4em;border-radius:50%;background:"
  + t.muted.to-hex() + ";box-shadow:0 0 0 .3em "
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
  split: (1fr, 1fr),
  embed(html: lamp, width: 100%, height: 190pt, bridge: "lamp",
        // In paged output nothing can run, and `embed` would leave a
        // labelled grey box. `fallback` puts the lamp at rest there, so
        // whoever holds the handout can see what the frame holds.
        fallback: circle(radius: 24pt, fill: t.muted,
                         stroke: 5pt + t.border)),
  stagger[
    - `bridge: "lamp"` names the frame, `bridge-job` sends it a dictionary on
      a step. The lamp changes for that reason and no other.
    - The document announces itself with
      `postMessage({typstage: 1, ready: 1})`, or it gets nothing.
    - Paging back replays the run with a `reset`, so a job has to be
      repeatable.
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
  context text(size: 0.85em, fill: muted)[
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
  let r = 74pt
  let w = 2 * r + 30pt
  // Nicht `t`: so heisst weiter oben die Farbwelt des Decks.
  let winkel = 1.0472       // 60 degrees, where the drawing stands still
  let px = r * calc.cos(winkel)
  let py = r * calc.sin(winkel)
  box(width: w, height: w, {
    place(dx: w / 2 - r, dy: w / 2 - r,
          circle(radius: r, stroke: 1.6pt + t.muted, fill: none))
    place(line(start: (15pt, w / 2), end: (w - 15pt, w / 2),
               stroke: 1pt + t.border))
    place(line(start: (w / 2, 15pt), end: (w / 2, w - 15pt),
               stroke: 1pt + t.border))
    place(line(start: (w / 2 + px, w / 2), end: (w / 2 + px, w / 2 - py),
               stroke: 3pt + live))
    place(line(start: (w / 2, w / 2), end: (w / 2 + px, w / 2 - py),
               stroke: 3pt + t.muted))
    place(dx: w / 2 + px - 4.5pt, dy: w / 2 - py - 4.5pt,
          circle(radius: 4.5pt, fill: live, stroke: none))
  })
}

#v(1fr)

#side-by-side(
  split: (1fr, 1.05fr), align: horizon,
  // Feste Breite statt `100%`, und der Ausschnitt hat dasselbe Verhältnis.
  // `ggb-view` setzt x und y getrennt, also streckt ein Bereich, der nicht zum
  // Kasten passt, eine Achse: gemessen wurde der Einheitskreis hier zur Ellipse,
  // ehe die beiden Verhältnisse zusammenfielen. 360 zu 250 ist 1,44, und 3,6 zu
  // 2,5 ist es auch.
  geogebra("circle", perspective: "G", width: 360pt, height: 250pt,
           grid: false, fallback: align(center, einheitskreis),
           link: "https://www.geogebra.org/calculator"),
  stagger[
    - `ggb-run` builds the construction, `ggb-view` sets the section of the
      plane, `ggb-style` nails colour and weight.
    - `ggb-tween` sends a value on a journey. `ggb-set` puts it where you
      want it with no journey at all.
    - `ggb-hide` and `ggb-show` keep the radius and the sine back;
      `ggb-animate` is GeoGebra's own, and it has no end.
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
           thickness: 2, label: false)
#ggb-style("P", target: "circle", at: "1-", color: live, point-size: 5)
#ggb-style("s", "c", target: "circle", at: "1-", thickness: 4, label: false)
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
  + "#r{font-size:.62em;display:flex;flex-wrap:wrap;gap:.35em 1.2em}"
  + "#r b{font-variant-numeric:tabular-nums;font-weight:600}"
  + "</style>"
  + "<svg id=\"s\" viewBox=\"0 0 400 130\" preserveAspectRatio=\"none\">"
  + "<line x1=\"0\" y1=\"65\" x2=\"400\" y2=\"65\" vector-effect=\"non-scaling-stroke\""
  + " stroke=\"" + t.border.to-hex() + "\" stroke-width=\"1\"/>"
  + "<polyline id=\"w\" fill=\"none\" vector-effect=\"non-scaling-stroke\""
  + " stroke=\"" + live.to-hex() + "\" stroke-width=\"2.4\" stroke-linejoin=\"round\"/>"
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
  split: (1.05fr, 1fr),
  embed(html: wave, width: 100%, height: 205pt,
        // On paper nothing is dragged, so the fallback is the wave at the
        // setting it starts on.
        fallback: {
          let w = 190pt
          let h = 66pt
          let punkte = range(0, 145).map(i => {
            let x = i / 144.0
            (x * w, h / 2 - calc.sin(x * 2 * 2 * calc.pi) * h * 0.44)
          })
          curve(stroke: 2pt + live, curve.move(punkte.first()),
                ..punkte.slice(1).map(curve.line))
        }),
  stagger[
    - No `bridge:` here and no jobs. This frame answers to a hand alone.
    - In the speaker view `m` swaps the pen for the pointer: hovering lights a
      dot on the wall, a press reaches into the frame. Both travel as
      fractions of the stage, so both windows hit the same point.
    - It reaches listeners, not native widgets. Build the control yourself.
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
#let nummer(n) = text(size: 11pt, fill: white, weight: 700,
  top-edge: "cap-height", bottom-edge: "baseline", str(n))
#let marke(n) = circle(radius: 9pt, inset: 0pt, fill: live, stroke: 1.5pt + white,
  align(center + horizon, nummer(n)))
#let punkt-text(n, body) = par(hanging-indent: 26pt, {
  context box(width: 18pt, place(top + left,
    dy: -9pt - measure(nummer(0)).height / 2 - 0.5pt, marke(n)))
  h(8pt)
  body
})

#let teile = (
  ((43%, 3.3%), [*What the room sees*, in words. `b` blacks it out, `e`
    freezes it; a tap here undoes both.]),
  ((0.4%, 9.4%), [*The slide.* The pen writes on it, and the room sees the
    strokes.]),
  ((60.3%, 5.4%), [*The note.* The part for this step stands large.]),
  ((31.8%, 88.5%), [*Up next* is the next step, not the next slide.]),
  ((1%, 90.2%), [*The bar.* Every button keeps its place; what does not work here
    is pale.]),
)

#speaker-note[
  Press `n` now and compare: the same five parts. The first press opens the
  window, a later one brings it forward. Extend the screen, do not mirror it --
  otherwise the room reads this note.
]

#v(1fr)

#side-by-side(
  split: (1.6fr, 1fr), gutter: 26pt, align: horizon,
  layout(size => {
    let w = size.width
    let h = w * 1640 / 2360
    box(width: w, height: h, {
      image("medien/pult-notes-pen.png", width: w,
        alt: "The speaker view: header, slide with pen strokes, note with step 3 marked, next step and the bar.")
      for (i, ((x, y), _)) in teile.enumerate() {
        place(top + left, dx: x * w - 9pt, dy: y * h - 9pt,
          anim(marke(i + 1), at: str(i + 2) + "-", enter: "fade"))
      }
    })
  }),
  {
    set text(size: 0.72em)
    set block(spacing: 0pt)
    set par(spacing: 0pt)
    for (i, (_, satz)) in teile.enumerate() {
      anim(punkt-text(i + 1, satz), at: str(i + 2) + "-", enter: "fade-up")
      v(18pt)
    }
    anim(text(fill: t.muted)[`,` opens "More", `?` lists all the keys.],
         at: "6-", enter: "fade")
  },
)

#v(1fr)

== Highlighter, eraser, and an empty board

// Cut out of two shots: the slide of one with the tools from its bar, and the
// board of the other. Corners in pixels of the picture, 2360 by 1640.
#let ausschnitt(datei, von, bis, breite, alt: none) = {
  let k = breite / (bis.at(0) - von.at(0))
  block(width: breite, height: (bis.at(1) - von.at(1)) * k, clip: true, radius: 4pt,
      stroke: 0.75pt + t.border,
      place(top + left, dx: -von.at(0) * k, dy: -von.at(1) * k,
            image(datei, width: 2360 * k, height: 1640 * k, alt: alt)))
}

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
    ausschnitt("medien/pult-marker.png", (24, 112), (1412, 892), 366pt,
      alt: "A word problem, the given numbers marked yellow and the question green.")
    v(10pt)
    ausschnitt("medien/pult-marker.png", (704, 1482), (1408, 1606), 366pt,
      alt: "Part of the bar: four highlighter colours, highlighter, eraser, undo, drawing settings.")
    v(10pt)
    text(size: 0.72em)[
      `⇧M`: the highlighter lies behind the text. The eraser takes a whole stroke
      or only that spot.
    ]
  },
  {
    set block(spacing: 0pt)
    set par(spacing: 0pt)
    anim(ausschnitt("medien/pult-board.png", (24, 112), (1412, 892), 366pt,
      alt: "A board with squares: a triangle, its angles in colour, their sum 180 degrees."),
      at: "2-", enter: "fade-up")
    v(10pt)
    anim(text(size: 0.72em)[
      `⇧B` or "Board": an empty board over any slide, with squares, lines, dots,
      axes or nothing. "Next" and "Back" only close it.
    ], at: "2-", enter: "fade-up")
    v(16pt)
    anim(text(size: 0.72em)[
      The sliders open "Drawing": three widths, more colours, one of your own.
      `speaker-view: (pen: (colors: ..))` sets the four in the deck.
    ], at: "3-", enter: "fade-up")
  },
)

#v(1fr)

== m: a dot on the wall

// What the class sees of the speaker's hand. `m` in the speaker view used to
// reach into embedded frames and do nothing anywhere else; now hovering over
// the slide copy lights a dot on the wall, at the same fraction of the stage
// in both windows. The two dots below are the dot itself, drawn large: a core
// in the deck's accent, a light ring and a dark ring, the proportions of the
// runtime's own gradient. One ring cuts it out of a light slide, the other out
// of a dark one, which is why its colour is free.
#let punkt(d, grund) = box(width: d, height: d, fill: grund, radius: 4pt, {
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
  split: (1fr, 1fr), align: top,
  {
    card(title: [The call])[
      #text(size: 0.72em, raw(lang: "typ",
        "#show: presentation.with(room: (\n  pointer: (size: 3%),\n))\n\n// pointer: (color: rgb(\"#00c853\"))\n// pointer: false  -- no dot at all"))

      #align(center, {
        punkt(58pt, t.paper)
        h(14pt)
        punkt(58pt, themes.night.paper)
      })
    ]
    v(10pt)
    text(size: 0.72em)[
      In the speaker view the seam between slide and note is a handle: drag it
      for more slide or more note.
    ]
  },
  stagger[
    - `n` opens the speaker view, `m` there picks the pointer. Hovering over
      the slide is enough: no button, no key.
    - It goes when the mouse leaves the slide, at the pen and at the next
      slide. A step keeps it: the term you point at is still the term.
    - Any colour will do. The light ring and the dark one carry the contrast,
      whichever ground the dot lands on.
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

#v(1fr)
#side-by-side(
  split: (1fr, 1.15fr), align: top,
  stagger[
    - $x^2 + 6x + 5$
    - $= x^2 + 6x + 9 - 9 + 5$
    - $= (x + 3)^2 - 4$
  ],
  card(title: [What you see and the class does not])[
    #text(size: 0.72em, raw(lang: "typ",
      "#speaker-note[\n  / 2: Which number is missing?\n  / 3: Mistake: 6 is squared.\n]\n#solution[Vertex $S(-3|-4)$]"))

    #text(size: 0.8em)[
      `n` opens the speaker view, `⇧S` the solution in it. Both are readable in
      the HTML file. The one to hand out is built with
    ]

    #text(size: 0.72em, raw("--input typstage-audience=students"))

    #text(size: 0.8em)[
      With `teacher` and `handout:` the paper carries notes and solutions.
    ]
  ],
)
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
  split: (1fr, 1.15fr), gutter: 26pt, align: horizon,
  ausschnitt("medien/pult-class.png", (1430, 110), (2338, 780), 340pt,
    alt: "The sheet Class: 7a chosen and saved, 7b, No class, a field for a new class, Save file and Load file."),
  text(size: 0.88em, stagger[
    - `⇧K` picks the class. Each keeps its own strokes, texts, gaps, boards and
      values. Chosen in the speaker view, the name stays off the wall.
    - The browser on this computer keeps them. For good, or for another
      computer, there is "Save file".
    - `,` and "Lesson as PDF …": the slides the class has seen, with all that
      was added, and without notes and solutions.
    - Print it from the browser, or have Typst set it: the sheet saves the
      file and copies the command.
  ]),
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
// The list stands on the left and the card on the right for the clock's
// sake: pinned, it lands at the lower right of the stage, and there the
// slide leaves room. With the list on the right the running clock sat on
// its last line -- on the very slide that says the task stays readable.
#speaker-note[
  Press `3`: three minutes start on this slide and read in fives. Page on to
  the horn and the video -- the clock stays with the class and leaves both
  readable. Come back and press `0`.
]

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  stagger[
    - `3` starts three minutes, `0` ends them. No second window needed.
    - Pinned: resize the stage; the clock follows its position and scale.
    - `step: 5`: first 03:00, then 02:55 after five seconds.
      The last five seconds count singly.
    - On a slide with a `cue` or gaps the digits reveal those instead. `b`
      blacks out the hall, not the clock.
  ],
  card(title: [The call])[
    #text(size: 0.72em, raw(lang: "typ",
      "#show: presentation.with(room: (\n  clock: (step: 5),\n))\n\n// clock: (digits: false)  -- keys off"))

    #align(center, box(fill: black.transparentize(20%), radius: 8pt,
      inset: (x: 16pt, y: 9pt),
      text(fill: white, size: 1.5em, weight: "bold", font: "DejaVu Sans Mono",
           [03:00])))
  ],
)

#v(1fr)

== sounds: a signal the class knows

// A key, a sound file, heard in the hall and only there: the speaker sits at
// the machine, the speakers are in the room. The file travels beside the HTML
// like the video does; the package ships none. This one is made for the deck
// -- three sawtooth tones out of `ffmpeg`, nobody's recording -- and the
// command that makes it stands in `medien/PROVENANCE.md`. The curve under the
// listing is those three tones summed over the first twelve milliseconds,
// before the filters round them off.
#let horn = {
  let w = 300pt
  let h = 46pt
  let n = 360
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
  box(width: w, height: h, curve(stroke: 1.2pt + live,
    curve.move(pkt.first()), ..pkt.slice(1).map(curve.line)))
}

#speaker-note[
  Press `a`. With the speaker view open it sounds in the hall only, whichever
  window has the keyboard.
]

#v(1fr)

// List left, card right, as on the clock slide before: a clock pinned
// there and carried over by paging on lands at the lower right.
#side-by-side(
  split: (1fr, 1fr), align: top,
  stagger[
    - `a` plays it, in either window, and it sounds in the hall only.
    - #box(text(size: 0.85em, raw("a g i p q s u v w y"))) are free. A
      key the runtime already has stops the build and lists them.
    - A missing file shows up in the runtime's error list as the page loads,
      not when somebody presses the key.
  ],
  card(title: [The call])[
    #text(size: 0.72em, raw(lang: "typ",
      "#show: presentation.with(room: (\n  sounds: (a: \"medien/airhorn.mp3\"),\n))"))

    #align(center, horn)
    #align(center, text(size: 0.6em, fill: t.muted)[
      the first twelve milliseconds: three sawtooth tones
    ])
  ],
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

#side-by-side(
  split: (1fr, 1fr), align: top,
  stagger[
    - `audio(…)` puts a recording on the slide, with controls the browser
      draws.
    - `start` and `end` cut a passage out of a longer file, `loop` repeats it.
    - `at:` reveals it like anything else, and `autoplay` starts it as the
      slide arrives.
    - On paper a labelled box stands in its place, the same way a video shows
      its poster.
  ],
  card(title: [The call])[
    #text(size: 0.72em, raw(lang: "typ",
      "#audio(\"medien/airhorn.mp3\", width: 260pt)\n\n// a passage, repeated:\n// #audio(\"talk.mp3\", start: 12, end: 20, loop: true)"))
    #v(0.7em)
    #align(center, audio("medien/airhorn.mp3", width: 260pt))
  ],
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
// The clip under the listing is live and runs on this deck's bell: in the
// hour before 08:15 it waits on its first frame to end on the minute, at any
// other time it plays from the start.
#let glocken = build(from => {
  let w = 390pt
  // The column on the left holds the time the room is unlocked.
  let links = 50pt
  let zeile = 46pt
  let achse = 3 * zeile + 2pt
  // Minutes since midnight onto the axis, 07:40 to 08:25.
  let x(m) = links + (m - 460) / 45 * (w - links)
  let zwei(n) = if n < 10 { "0" + str(n) } else { str(n) }
  let uhr(m) = zwei(calc.quo(m, 60)) + ":" + zwei(calc.rem(m, 60))
  let balken(von, bis, farbe) = place(dx: x(von), dy: 6pt,
    rect(width: x(bis) - x(von), height: 11pt, fill: farbe, stroke: none))
  let reihe(offen, satz) = box(width: w, height: zeile, {
    place(dy: 4pt, text(size: 0.66em, weight: "bold", uhr(offen)))
    if offen > 495 {
      balken(offen, 505, live)
    } else if offen < 485 {
      place(dx: x(offen), dy: 11.5pt,
            line(length: x(485) - x(offen),
                 stroke: (paint: t.muted, thickness: 1.5pt, dash: "dashed")))
      balken(485, 495, live)
    } else {
      balken(485, offen, t.border)
      balken(offen, 495, live)
    }
    place(dx: x(offen) - 3.5pt, dy: 8pt, circle(radius: 3.5pt, fill: t.ink))
    place(dx: links, dy: 22pt, text(size: 0.58em, fill: t.muted, satz))
  })
  box(width: w, height: achse + 20pt, {
    place(line(start: (links, achse), end: (w, achse), stroke: 1pt + t.border))
    for m in (465, 480, 495) {
      place(dx: x(m), dy: achse - 3pt, line(length: 6pt, angle: 90deg,
                                          stroke: 1pt + t.border))
      place(dx: x(m) - 20pt, dy: achse + 5pt,
            box(width: 40pt, align(center, text(size: 0.58em, fill: t.muted,
                                                 uhr(m)))))
    }
    place(dx: x(495), dy: 0pt, line(length: achse, angle: 90deg,
                                    stroke: 1.5pt + t.ink))
    place(dx: x(495) + 5pt, dy: achse - 14pt, text(size: 0.58em)[bell])
    for (k, offen, satz) in (
      (1, 491, [starts six minutes in and plays the last four]),
      (2, 470, [waits on its first frame, starts by itself at 08:05]),
      (3, 496, [a minute late: no plan, it plays from the start]),
    ) {
      place(dy: (k - 1) * zeile, from(k, reihe(offen, satz)))
    }
  })
}, steps: 3)

#speaker-note[
  Three rooms, one ten-minute video: page through them. The clip on the left
  runs on this deck's bell.
]

#v(1fr)

#side-by-side(
  split: (1fr, 1.25fr), align: top,
  {
    card(title: [The call])[
      #text(size: 0.72em, raw(lang: "typ",
        "#show: presentation.with(\n  room: (bell: \"08:15\"),\n)\n#video(\"intro.mp4\", ends-at: auto)\n\n// without a bell: ends-at: \"08:15\""))
    ]
    // Under the card and not inside it: in the card the live video sat on
    // the last line of the listing in the browser, while the PDF showed a gap.
    v(12pt)
    align(center, video("demo.mp4", width: 128pt, height: 72pt, muted: true,
      ends-at: auto, radius: 4pt, poster: image("demo-poster.png")))
    // Said on the slide and not only in the note: at any hour but the one
    // before 08:15 the clip plays once and stops, and in that hour it stands
    // on its first frame -- both look broken to a room that is not told.
    align(center, text(size: 0.6em, fill: t.muted)[
      this clip runs on the bell: in the hour before 08:15 it waits on its
      first frame, at any other time it plays from the start
    ])
  },
  glocken,
)

#v(1fr)

= Look and output

== Themes are dictionaries

#v(1fr)

#side-by-side(
  split: (1.2fr, 1fr), align: top,
  card(title: [Three ways])[
    `themes.night` takes one of the #themes.len() that ship with the package.

    `themes.lesson + (accent: blue)` changes one. A theme is a dictionary, so
    `+` is all it takes.

    `theme(paper: …, ink: …, accent: …)` builds one from scratch.
  ],
  callout(title: [What is inside])[
    Colours, fonts, sizes, and one word each for the built shapes: `header`,
    `footer`, `progress`. The title and section slides are functions, whole
    pictures and not variations on one another. In the classroom themes the
    header is one too.
  ],
)

#v(1fr)

// One swatch: the colour itself next to its name. Written once here so the four
// exported colours are shown by the same shape instead of four hand-built boxes.
#let swatch(c, name) = box(baseline: 0.15em, {
  box(height: 0.72em, width: 0.72em, radius: 2pt, fill: c,
      stroke: 0.5pt + luma(70%))
  h(0.35em)
  raw(name)
})


// The third way, taken rather than described. A theme is a dictionary, so one
// built here can be read straight back out again.
#let eigen = theme(paper: rgb("#fffdf6"), ink: rgb("#22252b"),
                   accent: rgb("#0f766e"), muted: rgb("#5b6472"))

#anim(text(size: 0.85em)[
  Built on this slide with `theme(…)`: #swatch(eigen.paper, "paper")
  #swatch(eigen.ink, "ink") #swatch(eigen.accent, "accent")
  #swatch(eigen.muted, "muted") — #eigen.keys().len() keys, and
  this deck's own theme has #t.keys().len().
], at: 2, enter: "fade-up")

== Classroom themes and the class code

// The classroom themes take their accent from a class code, all but `siegel`,
// whose red belongs to the picture. The number is counted and not written: a
// ninth theme came in 0.4.0, and "eight" stood here above nine names. The four
// helpers behind that are exported, so a deck can colour its own pieces the
// same way: here they are called rather than described.
The package has #themes.keys().slice(5).len() themes for the classroom:
#themes.keys().slice(5).map(raw).join([, ]).
`presentation(class: "MA-07")` picks the line above the title and the subject
colour; `siegel` keeps its own red.

#v(0.6em)

#side-by-side(
  split: (1fr, 1.25fr), align: top,
  card(title: [From the class code])[
    `subject-line("MA-07")` gives #subject-line("MA-07").

    `class-accent("PH-9")` gives #swatch(class-accent("PH-9"), "PH")
  ],
  card(title: [Every subject])[
    #set text(size: 0.8em)
    #grid(columns: 2, column-gutter: 1em, row-gutter: 0.5em,
      ..subject-accents.pairs().map(((k, c)) => [#swatch(c, k) #subject-names.at(k)]))
  ],
)

#v(1fr)

== Palettes, and the contract they are held to

// A palette is colour on its own, apart from fonts and sizes. Five ship with
// the package, and those five are held to a contrast contract by an assertion
// in `palettes.typ`: a palette that misses it does not compile. `contrast` is
// the instrument -- the WCAG ratio of two colours, 1 to 21 -- and
// `palette-report` is the reading it takes, one row per pair.
//
// The numbers are measured while this deck compiles, so the slide cannot go
// stale when a colour moves.
#v(1fr)

#side-by-side(
  split: (1.15fr, 1fr), align: top,
  stagger[
    - Five of them: `light`, `mono`, `textbook`, `parchment`, `dark`.
      A theme carries one and adds the rest.
    - `contrast(black, white)` is #calc.round(contrast(black, white)) --
      the largest there is. WCAG names 4.5 for body text and 3.0 for lines
      and bars.
    - It is a report, not a gate: only the five bundled palettes face the
      assertion. A palette written in a deck faces nothing.
  ],
  {
    let bericht = palette-report(palettes.dark)
    table(
      columns: (auto, auto, auto),
      stroke: none,
      inset: (x: 0pt, y: 4pt),
      column-gutter: 14pt,
      align: (left, right, left),
      table.header(
        text(size: 0.72em, fill: t.muted)[`palettes.dark`],
        text(size: 0.72em, fill: t.muted)[measured],
        text(size: 0.72em, fill: t.muted)[wants],
      ),
      ..bericht.map(f => (
        text(size: 0.78em, raw(f.pair)),
        text(size: 0.78em)[#calc.round(f.ratio, digits: 2)],
        text(size: 0.78em, fill: if f.ok { done } else { live })[#f.min],
      )).flatten(),
    )
  },
)

#v(1fr)

== What else the package hands out

#v(1fr)

// Each bullet prints its own value instead of describing it: the numbers and
// file names below are read out of the package while it compiles, so this slide
// cannot go stale when the package moves on.
#stagger[
  - `slide-width`, `slide-height` and `slide-margin`: the stage everything is
    measured on. Here #calc.round(slide-width.pt(), digits: 1)pt ×
    #calc.round(slide-height.pt(), digits: 1)pt with a
    #int(slide-margin.pt())pt margin.
  - #swatch(dark, "dark") #swatch(accent, "accent") #swatch(paper, "paper")
    #swatch(muted, "muted"): the default palette, for decks that would rather
    build on it than replace it.
  - `runtime-version` and `runtime-files`: the runtime's CSS and JavaScript,
    for `assets: "split"`, where they sit beside the HTML file rather than
    inside it: #runtime-files.map(f => raw(f.name)).join([, ]).
]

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
  split: (1fr, 1.05fr), align: top,
  context {
    let deck = info()
    card(title: [What info() answers here])[
      #set text(size: 0.85em)
      Slide #deck.slide.number of #deck.slide.total, step #deck.step.number of
      #deck.step.total, in section #deck.section.number of
      #deck.section.total, #emph(deck.section.title).
    ]
  },
  context {
    card(title: [What deck-outline() answers])[
      #set text(size: 0.78em)
      #for a in deck-outline() [
        #a.number.~#a.title #h(1fr) #a.count slides \
      ]
    ]
  },
)

#anim(text(size: 0.85em, fill: t.muted)[
  Both are read off the state every slide already carries: no `query`, no
  second walk over the document, and the same answer in the HTML and in the
  PDF.
], at: "2-", enter: "fade")

#v(1fr)

== contents: the deck lists itself

// `deck-outline()` one floor up, made into something a reader can click.
// The list is not written by hand: it is the deck's own structure, so it
// cannot fall out of step with the slides it names.
#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [The call])[
    #text(size: 0.72em, raw(lang: "typ",
      "== Contents\n#contents()\n\n// part of it, and saying where we stand\n#contents(from: 1, to: 8, highlight: true)"))

    Every entry links to its section slide, and back. In the talk the
    click is a jump; on paper a PDF link.
  ],
  card(title: [What it looks like])[
    #text(size: 0.8em)[
      #contents(from: 1, to: 3)
    ]

    // Space by hand: `card` sets block spacing to zero for its head, and the
    // rule reaches into the body. The list is a block, and without this line
    // the sentence below sat on its last entry -- so since 0.1.1, measured on
    // this slide and on a three-section deck of nothing else.
    #v(0.7em)

    #text(size: 0.72em, fill: t.muted)[
      Numbers and titles take the palette of the deck. A deeper level
      steps in; `highlight: true` marks where the talk stands.
    ]
  ],
)

#anim([`number:` and `title:` each take a function and replace the cell;
       `number: none` drops the column. The route at the start of this deck
       is one call, `contents(highlight: true)`.], at: 2, enter: "fade-up")

#v(1fr)

== section-back: the way back, in the deck's words

// Every section slide carries a link back to the contents at its foot. The
// theme keeps the place and the link; `section-back:` on `presentation` gives
// the body, and this deck's own call stands in the listing -- the one at the
// top of this file, so every section slide of the tour carries it. A `text`
// of one's own inside the body beats the accent, which is the way to a
// different colour on a ground where the accent reads too quietly.
#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [The call])[
    #text(size: 0.72em, raw(lang: "typ",
      "#show: presentation.with(\n  section-back: back =>\n    text(fill: white)[#back.word\n      · slide #back.contents.number],\n)\n\n// section-back: [Back to the agenda]\n// section-back: none"))
  ],
  stagger[
    - The theme sets it in the accent: on this deck's section ground
      #calc.round(contrast(live, t.strong), digits: 2) to 1, white
      #calc.round(contrast(white, t.strong), digits: 2). Your own `text` wins.
    - `auto` is the word in the deck's language, `none` drops the link. A
      function also gets the section's `number`, `title` and `depth`.
    - It leads to the nearest contents before -- here the route at the
      start -- and stands left in a deck that reads from the right.
  ],
)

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
#stagger(dim: true)[
  A slide is a viewport. The body is laid out on a canvas, and normally the
  two are the same size.
][
  $ 3x + 5 = 20 $
][
  $ 3x = 15 $
][
  $ x = 5 $
][
  $ "and the check:" quad 3 dot 5 + 5 = 20 $
][
  $ 2y - 4 = 10 $
][
  $ 2y = 14 $
][
  $ y = 7 $
][
  The canvas grew with the calculation, and the view came along. The title
  above did not: it stays put while the lines pass under it.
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
  split: (1fr, 1fr), align: top,
  card(title: [The call])[
    #text(size: 0.72em, raw(lang: "sh", "typst compile tour.typ tour.pdf"))

    #text(size: 0.72em, raw(lang: "sh",
      "# with what class 7a wrote:\ntypst compile tour.typ 7a.pdf \\\n  --input typstage-annotations=7a.json"))

    #text(size: 0.72em, raw(lang: "typ",
      "// a page per step:\n#show: presentation.with(\n  pages: \"step\",\n)"))
  ],
  stagger(dim: true)[
    - The PDF carries an outline: a bookmark for every slide with a title,
      under its section.
    - `pages: "step"` gives every step a page of its own. The outline still
      names each slide once.
    - What rests dimmed has not gone. On paper this list stands whole.
  ],
)

#v(1fr)

== bundle: three outputs, one run

// The one function of the package this deck cannot show at work, and it gets a
// slide of its own for saying so. Appended to the closing slide it ran 33
// points off the bottom of the stage -- measured, not guessed.
#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [The call])[
    #text(size: 0.66em, raw(lang: "typ",
      "#bundle(\n  theme: themes.lesson,\n  title: [Completing the Square],\n  html: \"talk.html\",\n  slides: \"slides.pdf\",\n  handout: \"handout.pdf\",\n)[\n  = A section\n  == A slide\n]"))
  ],
  card(title: [The one command])[
    #text(size: 0.66em, raw(lang: "sh",
      "typst compile \\\n  --features bundle,html \\\n  --format bundle \\\n  talk.typ out"))

    Since 0.15 Typst writes several files from one run, and everything
    here sits in one source anyway.
  ],
)

#anim(callout(title: [Why this slide only quotes it])[
  #text(size: 0.82em)[
    A file that calls `bundle` compiles *only* with `--format bundle`. This
    deck has to come out as HTML *and* as PDF, so it cannot call what it is
    about. Whoever wants both puts the body into a `#let`.
  ]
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

#statement(size: 1.45em)[
  One file, and the functions of the package have now stood on a slide of it.
]

// Named and not passed over: the subtitle promises every function.
#align(center, text(size: 0.8em)[
  All but one group: `desmos` and its `dsm-*` calls work like GeoGebra, but
  need an API key, and this file is public.
])

#v(1fr)

== Where to start

// Das Zeichen klein, als Quelle für den Flug auf die letzte Folie. Es steht
// als SVG im Paket und ist von Typst gesetzt wie alles andere auch; die
// Schrift ist beim Ausgeben in Pfade umgesetzt, es hängt also an keiner
// installierten Schrift.
#v(0.45fr)

#align(center, morph(<zeichen>, match: "block",
                     image("../assets/logo.svg", width: 128pt)))

#v(0.35fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [The whole file])[
    #text(size: 0.68em, raw(lang: "typ",
      "#import \"@preview/typstage:0.6.0\": *\n#show: presentation.with(\n  theme: themes.default,\n  title: [My talk],\n  handout: 3,\n)\n\n= First section\n== First slide\nOne point."))
  ],
  card(title: [The three commands])[
    #text(size: 0.68em, raw(lang: "sh",
      "typst compile talk.typ talk.html \\\n  --format html --features html\n\ntypst compile talk.typ slides.pdf\n\n# handout: 3 is set in the file\ntypst compile talk.typ handout.pdf"))
  ],
)

// The keys the runtime actually listens for, read out of its own key handler
// rather than out of memory. `s` for the speaker note and `p` for a print view
// stood here for a while and neither exists: there is no branch for either,
// in the talk window or in the speaker view.
#anim(callout(title: [In the browser])[
  #text(size: 0.78em)[
    `→` `←` one step · `Home` `End` first, last · `o` overview · `f` full
    screen · `b` black · `n` speaker view · `⇧B` board · `⇧K` class ·
    `1`--`9` class clock, `cue` point or gap · `0` clock off · `a` the
    horn · `?` key help
  ]
], at: 2, enter: "rise")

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

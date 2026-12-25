// Giving a deck its look: palette, contrast, and the labels.
//
//   typst compile anziehen.typ anziehen.html --format html --features html
//   typst compile anziehen.typ anziehen.pdf
//
// This deck is `themes.default` and nothing else. Everything that makes it
// look unlike `theme-default.typ` next door is five palette entries and seven
// `show` rules on labels -- the two instruments the talk is about -- plus the
// colour of one link, set through `section-back`. There is no theme of its
// own anywhere in this file, and that is the argument: a look you can reach
// from outside is a look you never have to fork.
//
// Three heading levels (`slide-level: 3`), so the section slides carry the
// path they hang under and the structure is visible rather than described.
// And `overflow: "error"`: a talk about design that shipped a slide running
// off its own canvas would be arguing against itself.

#import "@preview/typstage:0.7.0": *

// ── The palette ────────────────────────────────────────────────────────────
// Five of the eight entries. `surface`, `border` and `inverted` are not named
// and are therefore not touched: `palette:` overwrites partially, and this
// deck keeps the theme's white card surface and its light hairline.
//
// The five were measured, not chosen by eye, and `accent` is the hard one. It
// has to hold on the paper *and* on the ink, because an inverted slide puts
// the ink behind it, and no colour can be far from both at once. The ceiling
// is exactly the square root of the contrast between the two grounds: here
// paper against ink measures 15.16, so nothing reaches past 3.89 on both, and
// only a colour sitting halfway between them gets there. This accent measures
// 4.05 and 3.75; the slide "Two grounds, one accent" prints both numbers
// rather than repeating them from here.
#let p = (
  paper: rgb("#f5f3ee"),
  ink: rgb("#1b1e1c"),
  strong: rgb("#20372c"),
  accent: rgb("#41836a"),
  muted: rgb("#5f6b62"),
)

// What the deck actually runs on: the theme's eight with those five laid over.
// `palette-report` measures a whole palette and the deck hands `presentation`
// only a part, so the merge is written out here -- it is the same one the
// package makes internally, and slide "Seven pairs, one contract" measures it.
#let merged = (
  paper: themes.default.paper, ink: themes.default.ink,
  strong: themes.default.strong, accent: themes.default.accent,
  muted: themes.default.muted, surface: themes.default.surface,
  border: themes.default.border, inverted: themes.default.inverted,
) + p

// Listings run at one size throughout. `raw` starts from 0.8 em of what stands
// around it, so the number is larger than the type it gives: about 17 pt.
#let listing(body) = text(size: 0.9em, raw(lang: "typ", block: true, body))

// ── Seven rules, and the whole look of this deck ────────────────────────────
// They stand *here*, above `#show: presentation`, because that is the one
// place that reaches everything: the slide ground, the chrome layer with
// title, footer and progress, the title slide and every section slide. The
// `style:` hook below would reach three of these seven and stay silent about
// the other four.
//
// Four of them are type and take `set text(..)`; one is a rectangle and takes
// `set rect(..)`; two are surfaces built from a block and take
// `set block(..)`. Which of the three a label wants is a property of the
// shape, and the manual's inventory names it for each one.
#show label("ts-slide-title"): set text(weight: 500, tracking: 0.02em)
#show label("ts-slide-number"): set text(size: 0.8em, tracking: 0.08em)
#show label("ts-title-slide-byline"): set text(size: 0.9em, tracking: 0.06em)
#show label("ts-statement"): set text(fill: p.strong, weight: 500)
#show label("ts-slide-footer-rule"): set rect(fill: p.strong)
#show label("ts-card"): set block(stroke: 1.2pt + p.strong)
#show label("ts-callout"): set block(radius: 0pt)

#show: presentation.with(
  theme: themes.default,
  palette: p,
  // Three levels: `=` and `==` open a section slide, `===` opens a slide.
  slide-level: 3,
  // Every body is measured against the room the theme gives it, and a slide
  // that overruns stops the build instead of reaching the projector.
  overflow: "error",
  title: [Dressing a Deck],
  subtitle: [Why contrast is arithmetic, and why a theme is not a fork],
  author: [typstage #runtime-version],
  date: [26 August 2026],
  // A cross-fade throughout. The deck argues that a look should stay out of
  // the way of what is on the slide; a sliding or zooming page change would
  // be the first thing to break that promise.
  transition: "fade",
  // The link back to the contents at the foot of every section slide. The
  // theme sets it in the colour that reads on its section ground, and this
  // deck says white in so many words. A `text` inside the body beats the
  // theme's colour; the slide "The way back is measured too" prints what
  // white and the ink measure on the accent.
  section-back: back => text(fill: white)[#back.word],
  style: it => { set par(justify: false); it },
)

= Colour

== A palette is not a design

=== Where we are going

#speaker-note[
  Thirty seconds, no more. The list is not typed out: it is the deck's own
  outline, so it cannot fall out of step with the slides it names. The two
  levels are set apart by the indent -- parts flush, chapters stepped in.
]

#v(1fr)
#text(size: 1.15em, contents())
#v(1fr)

=== A theme says how, a palette says what

#speaker-note[
  Do not name any function yet. The split is the whole talk, and it is easier
  to sell before anyone has an API in front of them.
]

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [The design])[
    Where the title ends and the body begins. How far the rule sits below the
    heading. What a section slide *is*.
  ],
  card(title: [The colour])[
    Eight entries: seven colours, and whether the ground is dark.

    #grid(columns: (1fr,) * 7, column-gutter: 5pt,
      ..("paper", "ink", "strong", "accent", "muted", "surface", "border").map(k =>
        rect(width: 100%, height: 30pt, fill: merged.at(k),
             stroke: 0.8pt + p.muted)))
  ],
)

#anim(callout(title: [Which is why there is no second dark theme])[
  The classroom look is still the classroom look in a darkened room. Darkness
  is a palette, not a design.
], at: 2, enter: "fade-up")

#v(1fr)

=== Five entries changed, three left standing

#speaker-note[
  The point to land here is "partial". Nobody hands over eight colours; people
  move one and want the rest to stay where they were.
]

#v(1fr)

// One chip per entry, out of the merged palette and not out of the listing
// beside it: what is shown is what the deck runs on.
#let chip(key) = grid(
  columns: (44pt, 1fr), column-gutter: 12pt, align: horizon,
  rect(width: 100%, height: 26pt, fill: merged.at(key), stroke: 0.8pt + p.muted),
  raw(key),
)

#side-by-side(
  split: (410pt, 1fr), gutter: 30pt, align: horizon,
  listing("#show: presentation.with(
  theme: themes.default,
  palette: (
    paper:  rgb(\"#f5f3ee\"),
    ink:    rgb(\"#1b1e1c\"),
    strong: rgb(\"#20372c\"),
    accent: rgb(\"#41836a\"),
    muted:  rgb(\"#5f6b62\"),
  ),
)"),
  grid(
    columns: (1fr, 1fr), column-gutter: 14pt, row-gutter: 10pt,
    grid.cell(colspan: 2)[*Changed by this deck*],
    ..("paper", "ink", "strong", "accent", "muted").map(chip),
    [],
    grid.cell(colspan: 2)[#v(0.3em) *Kept from the theme*],
    ..("surface", "border").map(chip),
    grid.cell(colspan: 2)[#v(0.3em) A key that is not one of the eight is refused
      by name.],
  ),
)

#v(1fr)

== Contrast is arithmetic

=== What the eye says, what the number says

#speaker-note[
  Read the swatch out loud before showing the number: "would you call that
  light?" Everyone says yes. Then the 1.96.
]

#v(1fr)

// The sage from the package's own comments, and the reason the contract
// exists. `contrast` is called here rather than the number written down: a
// figure on a slide about measurement should be measured on the slide.
#let sage = rgb("#aebdb3")

#side-by-side(
  split: (1fr, 1fr), gutter: 30pt, align: horizon,
  block(width: 100%, height: 170pt, fill: sage,
        align(center + horizon, text(fill: white, size: 2em)[White on sage])),
  [
    Typst's `color.luma` calls this ground
    #calc.round(luma(sage).components().first() / 1%, digits: 1) percent light.
    So white on it must be fine?

    #statement(size: 2.6em, above: 0.1em, below: 0.1em)[
      #calc.round(contrast(white, sage), digits: 2) : 1
    ]

    #align(center)[Body text wants 4.5 : 1.]
  ],
)

#anim(callout(title: [Two questions, not one])[
  "Does this look light" is about lightness. "Can this be read on it" is a ratio
  of two luminances, and only that one matters on a slide.
], at: 2, enter: "fade-up")

#v(1fr)

=== Seven pairs, one contract

#speaker-note[
  This table is computed while the deck is built. If someone in the room
  suggests another green, the honest answer is: change the line and look.
]

#v(0.6em)

// Measured, not typed. Every number below comes out of `palette-report` at
// build time, so the table cannot drift away from the palette above it.
//
// The size comes from a `set` rule in a content block, not from
// `text(size: .., table(..))`: a table handed to `text` as an argument
// arrives in a slide body with its rows collapsed into one paragraph.
#[
#set text(size: 0.88em)
#table(
  columns: (auto, auto, auto, 1fr),
  stroke: none,
  align: (left, right, right, left),
  inset: (x: 6pt, y: 5pt),
  // A plain row, not `table.header`: the table never breaks across a page
  // here, and the header would only make the paged export complain.
  text(fill: p.muted)[Pair], text(fill: p.muted)[Measured],
  text(fill: p.muted)[Wants], text(fill: p.muted)[What for],
  ..palette-report(merged).map(f => (
    raw(f.pair),
    text(fill: if f.ok { p.accent } else { rgb("#b3261e") }, weight: "bold",
         str(calc.round(f.ratio, digits: 2))),
    str(f.min),
    // The report names every use; the first one is enough on a slide.
    text(fill: p.muted, f.role.split(",").first()),
  )).flatten()
)
]

#anim(callout(title: [A report, not a gate])[
  It measures and changes nothing. Only the bundled palettes are held to these
  seven pairs; the bundled *themes* deliberately are not.
], at: 2, enter: "fade-up")

=== Two grounds, one accent

#speaker-note[
  The cyan is the finding the whole contract was built to catch. Say the two
  numbers slowly: 9.77 and 1.59, same colour, one slide apart.
]

#v(1fr)

#let swatch(name, colour, ground, glyph, high: 62pt) = card(title: name)[
  #block(width: 100%, height: high, fill: ground, stroke: 0.5pt + merged.border,
         align(center + horizon, text(fill: colour, weight: "bold", size: 1.5em)[#glyph]))
  #align(center, text(size: 1.4em, weight: "bold",
    str(calc.round(contrast(colour, ground), digits: 2)) + " : 1"))
]

#side-by-side(
  split: (1fr, 1fr), align: top,
  swatch([This accent on the paper], p.accent, p.paper, [Aa]),
  swatch([The same on the ink], p.accent, p.ink, [Aa]),
)

#anim([An inverted slide swaps ground and text. The accent has to survive both.],
      at: 2, enter: "fade-up")

#anim(callout(title: [The colour that only ever had one ground])[
  `themes.legacy.night`'s cyan measures
  #calc.round(contrast(rgb("#5ec8f2"), rgb("#0f1319")), digits: 2) on its dark
  paper and #calc.round(contrast(rgb("#5ec8f2"), rgb("#e6ebf2")), digits: 2) on
  its own ink.
], at: 3, enter: "fade-up")

#v(1fr)

=== The way back is measured too

#speaker-note[
  Every section slide of this deck carries a link back to the contents at its
  foot. In the ink it would stand on the green at the ratio on the left; in
  white it stands at the one on the right, one line at the top of the file.
]

#v(1fr)

// The same `swatch` as on the slide before, on the section slide's ground:
// under `themes.default` that is the accent, darkened where white would not
// read on it. Measured here, not quoted.
#side-by-side(
  split: (1fr, 1fr), align: top,
  swatch([The ink on the accent], p.ink, p.accent,
         [Back to contents]),
  swatch([White on the accent], white, p.accent,
         [Back to contents]),
)

#anim(listing(
  "#show: presentation.with(\n  section-back: back => text(fill: white)[#back.word],\n)"),
  at: 2, enter: "fade-up")

#anim([Without it, the theme picks a colour that reads. Your own `text` wins.],
      at: 2, enter: "fade-up")

#v(1fr)

= Shape

== The labels

=== Halfway

#speaker-note[
  The same list again, now saying where we stand: colour is behind us, shape
  is running. One argument does that -- `highlight: true` -- and the running
  part and chapter keep the full ink while the rest steps back.
]

#v(1fr)
#text(size: 1.15em, contents(highlight: true))
#v(1fr)

=== Every shape the package draws carries one

#speaker-note[
  Point at the screen while saying this. The rule at the foot is one of the
  seven, and it is dark green because of a line, not because of a theme.
]

#v(1fr)

// Je Regel eine Zeile, wie oben im echten Deck auch. Umbrochen -- der
// Doppelpunkt am Zeilenende, der Rumpf darunter -- ist es kein gueltiges
// Typst mehr ("expected expression"), und die Hervorhebung fiel deshalb auf
// reinen Text zurueck. Ein Listing, das man nicht abtippen kann, ist kein
// Beispiel.
#listing("#show label(\"ts-slide-title\"): set text(weight: 500)
#show label(\"ts-slide-footer-rule\"): set rect(fill: p.strong)
#show label(\"ts-callout\"): set block(radius: 0pt)")

Three of the seven rules this deck wears: the title above, the rule at the foot,
the square corners of the note below.

The names run `ts-`, then the *place*, then the *part*.

#anim(callout(title: [No theme was harmed])[
  Not a key of `themes.default` was changed to get here.
], at: 2, enter: "fade-up")

#v(1fr)

=== Inside the text, never around it

#speaker-note[
  This is the slide to slow down on. Both halves below are the *same* colour
  and the *same* show rule; only the bracket moved. Let them find the
  difference before you say it.
]

// The two spellings, built exactly as the package builds them, so what
// happens below is the real behaviour and not an illustration of it. The
// label of the left one sits on the content *inside* the call; the label of
// the right one sits on a group *around* the finished call.
#let type-inside = text(fill: p.muted, [#[Reachable] <inside-type>])
#let type-outside = [#text(fill: p.muted)[Not reachable] <outside-type>]

#let area-inside = {
  set rect(fill: merged.border)
  [#rect(width: 100%, height: 22pt) <inside-area>]
}
#let area-outside = [#rect(width: 100%, height: 22pt, fill: merged.border) <outside-area>]

// Single lines in a card: without the grey field of a listing, which would be a
// box in the box.
#let code(..lines) = block(above: 0.7em, below: 0.7em, {
  set text(size: 0.95em, features: (calt: 0, liga: 0))
  lines.pos().map(z => if z == "" { hide[x] } else { raw(lang: "typ", z) }).join(linebreak())
})

// The four rules stand inside a content block, so they hold for this slide
// and no further. Every one of them asks for the same green.
#[
#show label("inside-type"): set text(fill: p.accent, weight: "bold")
#show label("outside-type"): set text(fill: p.accent, weight: "bold")
#show label("inside-area"): set rect(fill: p.accent)
#show label("outside-area"): set rect(fill: p.accent)

#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [Label inside the call])[
    #code("text(fill: gray, [#[..] <l>])")
    #align(center, type-inside)
    #code("set rect(fill: gray)", "[#rect() <l>]")
    #area-inside
  ],
  card(title: [Label around the call])[
    #code("[#text(fill: gray)[..] <l>]")
    #align(center, type-outside)
    #code("[#rect(fill: gray) <l>]", "")
    #area-outside
  ],
)
]

#anim(callout(title: [An explicit argument beats a rule])[
  A `show` rule sits *around* what it matched. An argument sits further in.
], at: 2, enter: "fade-up")

=== Where the rule has to stand

#speaker-note[
  The number worth quoting is the 13: those are the labels that stand in a
  body, and from inside the style hook they are the only ones that bite.
  Every other one fails silently. Silence is the expensive part.
]

#v(1fr)

#side-by-side(
  split: (1fr, 1fr), align: top,
  card(title: [Above the show rule])[
    *Everything:* the slide ground, title and footer, the title slide,
    every section slide.
  ],
  card(title: [Inside #raw(lang: "typ", "style:")], color: p.muted)[
    *The slide body only:* card, callout, statement, the stand-in for a video.
    Every other label stays silent, without a warning.
  ],
)

#anim([`style:` is right for the typography of the body. For labels there is one
       place: the line above `#show: presentation`.], at: 2, enter: "fade-up")

#v(1fr)

== Before you show it

=== The room a slide has

#speaker-note[
  Close on the three lines. If they remember only the middle one, the talk
  did its job.
]

#v(1fr)

#statement[
  A printed page shows an overrun at your desk. \ A talk shows it at the projector.
]

#anim([`overflow: "error"` stops the build and names *every* slide that runs
       over. This deck is built with it.], at: 2, enter: "fade-up")

#anim(callout(title: [Three things])[
  - Colour is a palette, arrangement is a theme.
  - Contrast is a ratio, so measure it.
  - Every shape on a slide already has a name.
], at: 3, enter: "fade-up")

#v(1fr)

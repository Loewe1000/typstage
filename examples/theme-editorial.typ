// themes.editorial: a talk for people who set type.
//
// "The Shape of a Page": why the four margins of a book are never equal, where
// the ratio 2 : 3 : 4 : 6 comes from, and what is left of it on a screen.
//
//   typst compile theme-editorial.typ theme-editorial.html --format html --features html
//   typst compile theme-editorial.typ theme-editorial.pdf
//
// As a handout instead of a talk: put `handout: 3` on `presentation(..)` for
// one build (three slides to a page, no transitions), then take the line out
// again. The deck itself runs without it.

#import "@preview/typstage:0.7.0": *

// A theme is a dictionary, so a deck may reach into its palette directly.
#let t = themes.editorial

#show: presentation.with(
  theme: t,
  title: [The Shape of~a~Page],
  subtitle: [Four margins, two diagonals and a screen],
  author: [A talk on book design],
  date: [6 November 2026],
  // Nothing hurried anywhere. This theme is paper and hairlines; a slide that
  // shoves the last one aside makes it look like a slide deck again.
  transition: "fade",
  transition-duration: 500,
  duration: 480,
  // 4:3 rather than 16:9. A talk about the proportion of a leaf should not
  // itself be stuck on a cinema screen.
  width: 800pt,
  height: 600pt,
  // The margins are deliberately unequal: the fore-edge twice the fold, the
  // foot twice the head. Not the canon's 2 : 3 : 4 : 6, because those numbers
  // only hold on a 2 : 3 leaf and this stage is 4 : 3. But the two facts
  // underneath them (slide 7) hold anywhere, and this is what they look like
  // when they are applied honestly rather than copied.
  margin: (left: 30pt, right: 60pt, top: 26pt, bottom: 52pt),
)

// ── Colours ────────────────────────────────────────────────────────────────
// Fixed once, here, and handed in everywhere they are used. The theme supplies
// the palette; these names say what a colour *means* in the drawings, so the
// meaning can be changed in one place.

#let edge = t.border.darken(20%)              // the cut edge of a drawn leaf
#let type-fill = t.muted.lighten(86%)         // where the type would stand
#let type-edge = t.muted.lighten(52%)
#let guide = t.accent                         // a construction line
#let hot = t.strong.transparentize(85%)       // the part under discussion
#let warm = t.accent.transparentize(80%)      // a margin being measured

// ── The drawing ────────────────────────────────────────────────────────────
// The talk looks at one object, a spread, six different ways, so there is one
// set of helpers and every figure is built from them. Each helper returns a box
// of exactly the same size, and that is what lets a figure sit inside `anim`,
// `alternatives` or `morph` without moving anything beside it.
//
// Pure Typst: `rect`, `line`, `circle`, `place`. No drawing package involved.

#let leaf-w = 226pt
#let leaf-h = leaf-w * 3 / 2      // the 2 : 3 leaf the canon assumes
#let spread-w = 2 * leaf-w

/// One transparent overlay, the size of the whole spread.
#let layer(body) = box(width: spread-w, height: leaf-h, body)

/// The two leaves, with any number of overlays on top. Later layers lie over
/// earlier ones. That is why the construction lines are always handed in
/// after the text blocks, or the blocks would bury them.
#let stage(..layers) = box(width: spread-w, height: leaf-h, {
  let leaf = rect(width: leaf-w, height: leaf-h, fill: t.surface,
                  stroke: 1pt + edge)
  place(top + left, leaf)
  place(top + left, dx: leaf-w, leaf)
  for l in layers.pos() { place(top + left, l) }
})

/// The canon as coordinates, on the recto, measured from the fold.
///
/// `f` is the inner margin as a fraction of the leaf width, and everything
/// follows from it: the block is `1 - 3f` of the leaf, the head is `f` of its
/// height, and the fore-edge and foot come out at twice their opposites. That
/// is the content of slide 7, written as arithmetic.
#let canon(f) = (
  w: leaf-w * (1 - 3 * f), h: leaf-h * (1 - 3 * f),
  x: leaf-w * f, y: leaf-h * f,
)

/// Both text blocks, mirrored about the fold.
#let blocks(f) = layer({
  let b = canon(f)
  let r = rect(width: b.w, height: b.h, fill: type-fill, stroke: 0.8pt + type-edge)
  place(top + left, dx: leaf-w - b.x - b.w, dy: b.y, r)   // verso
  place(top + left, dx: leaf-w + b.x, dy: b.y, r)         // recto
})

/// Two blocks with the same margin on all four sides: the page nobody sets.
#let even-blocks(m) = layer({
  let s = leaf-w * m
  let r = rect(width: leaf-w - 2 * s, height: leaf-h - 2 * s,
               fill: type-fill, stroke: 0.8pt + type-edge)
  place(top + left, dx: s, dy: s, r)
  place(top + left, dx: leaf-w + s, dy: s, r)
})

#let shade-fold(f) = layer(place(top + left, dx: leaf-w - leaf-w * f,
  rect(width: 2 * leaf-w * f, height: leaf-h, fill: hot, stroke: none)))

#let shade-thumb(f) = layer({
  let o = 2 * leaf-w * f
  place(top + left, rect(width: o, height: leaf-h, fill: hot, stroke: none))
  place(top + left, dx: spread-w - o,
        rect(width: o, height: leaf-h, fill: hot, stroke: none))
})

#let shade-field(f) = layer({
  let b = canon(f)
  place(top + left, dx: 2 * leaf-w * f, dy: b.y,
        rect(width: spread-w - 4 * leaf-w * f, height: b.h, fill: hot, stroke: none))
})

/// The leaf's own diagonal: head of the fold to foot of the fore-edge.
#let leaf-diagonal() = layer(place(top + left,
  line(start: (leaf-w, 0pt), end: (spread-w, leaf-h), stroke: 2pt + guide)))

/// The spread's diagonal: it begins on this leaf and ends on the one opposite.
#let spread-diagonal() = layer(place(top + left,
  line(start: (spread-w, 0pt), end: (0pt, leaf-h), stroke: 2pt + guide)))

/// A point on the first line, carried straight across to the second.
///
/// Both dots sit on their lines by arithmetic, not by eye: the point is at
/// `(f·w, f·h)` on the leaf diagonal, and at that height the spread diagonal
/// stands at `x = 2w(1 - f)`, which is exactly where the block's fore-edge
/// falls. That identity is the whole construction.
#let carry(f) = layer({
  let b = canon(f)
  let dot(x, y) = place(top + left, dx: x - 5pt, dy: y - 5pt,
                        circle(radius: 5pt, fill: guide, stroke: none))
  place(top + left, dx: leaf-w + b.x, dy: b.y,
        line(start: (0pt, 0pt), end: (b.w, 0pt),
             stroke: (paint: guide, thickness: 2pt, dash: "dashed")))
  dot(leaf-w + b.x, b.y)
  dot(leaf-w + b.x + b.w, b.y)
})

/// The four margins of the recto, shaded and named by their numbers.
#let canon-labels(f) = layer({
  let b = canon(f)
  let band(x, y, w, h, n, at: horizon) = {
    place(top + left, dx: x, dy: y, rect(width: w, height: h, fill: warm, stroke: none))
    place(top + left, dx: x, dy: y, box(width: w, height: h, inset: (y: 9pt), align(center + at,
      text(size: 17pt, weight: "bold", fill: t.strong, n))))
  }
  // At the bottom: halfway up, the spread's diagonal runs through this margin.
  band(leaf-w, b.y, b.x, b.h, [2], at: bottom)                     // fold
  band(leaf-w + b.x, 0pt, b.w, b.y, [3])                           // head
  band(leaf-w + b.x + b.w, b.y, leaf-w - b.x - b.w, b.h, [4])      // fore-edge
  band(leaf-w + b.x, b.y + b.h, b.w, leaf-h - b.y - b.h, [6])      // foot
})

/// The other object in the talk. Not a leaf: one surface, and no second one.
#let screen() = box(width: spread-w, height: spread-w * 9 / 16, {
  place(top + left, rect(width: 100%, height: 100%, fill: t.surface,
                         stroke: 3pt + t.strong, radius: 8pt))
  place(center + horizon, rect(width: 38%, height: 78%,
                               fill: type-fill, stroke: 0.8pt + type-edge))
})

/// A figure with one line under it. One line, always: `alternatives` sizes its
/// box by the largest version, and a caption that wrapped in only one of them
/// would make the whole column taller for all three.
#let plate(caption, ..layers) = block(width: spread-w, {
  stage(..layers)
  v(10pt)
  align(center, text(size: 0.8em, style: "italic", fill: t.muted, caption))
})

/// The recto alone, large, with its four margins shaded and named. `names` in
/// the order inner, head, outer, foot. The two upright margins are narrower
/// than any word, so a name there stands on its side.
#let page-w = 256pt
#let page(names, upright: false) = {
  let h = page-w * 3 / 2
  let (x, y) = (page-w / 9, h / 9)
  let (bw, bh) = (page-w * 2 / 3, h * 2 / 3)
  let word(turn, body) = {
    let w = text(size: 20pt, weight: "bold", fill: t.strong, body)
    if turn and not upright { rotate(-90deg, reflow: true, w) } else { w }
  }
  let band(dx, dy, w, h, turn, body) = place(dx: dx, dy: dy, rect(
    width: w, height: h, inset: 0pt, fill: warm, stroke: none,
    align(center + horizon, word(turn, body))))
  box(width: page-w, height: h, {
    place(rect(width: 100%, height: 100%, fill: t.surface, stroke: 1pt + edge))
    place(dx: x, dy: y, rect(width: bw, height: bh, fill: type-fill,
                             stroke: 0.8pt + type-edge))
    band(0pt, y, x, bh, true, names.at(0))
    band(x, 0pt, bw, y, false, names.at(1))
    band(x + bw, y, 2 * x, bh, true, names.at(2))
    band(x, y + bh, bw, 2 * y, false, names.at(3))
  })
}

// Two places for a title, and a reason for each. This theme sets it in a column
// beside the body wherever the body leaves room: the three slides about a single
// page have it there. A whole spread needs the full width, so those slides say
// `#title-above`.

// ═══════════════════════════════════════════════════════════════════════════

== Nothing is wrong with this page
#title-above

#speaker-note[
  Say nothing for a moment and let them look at it. Somebody always sees it
  before the sentence arrives. Equal margins are quick to set, and they are what
  an unconfigured word processor hands you. The usual explanation is taste, and
  taste is what we call a reason once we have stopped saying it out loud.
]

#side-by-side(
  split: (auto, 1fr),
  gutter: 26pt,
  plate([four margins, all the same], even-blocks(1 / 9)),
  [
    Every margin on this spread is the same width.

    // Not `#pause`: a pause is only read at the top level of a slide body, and
    // this paragraph lives inside a grid cell. `anim` is the way in here.
    #anim(at: 2, enter: "fade-up")[
      No carefully printed book looks like this, and has not for *five hundred
      years*.

      Why?
    ]
  ],
)

= What the margins answer to

== Three reasons, none of them taste
#title-above

// Figure and sentences run off the same steps on purpose: `alternatives` and
// `stagger` are both started at 1 and advance together, so each reason arrives
// with the part of the spread it is about. Nothing else on the slide moves,
// which is the only way the eye notices what did.
#side-by-side(
  split: (auto, 1fr),
  gutter: 26pt,
  alternatives(
    start: 1,
    align: center + horizon,
    plate([the fold takes its cut], blocks(1 / 9), shade-fold(1 / 9)),
    plate([the hand has to land], blocks(1 / 9), shade-thumb(1 / 9)),
    plate([two blocks, one field], blocks(1 / 9), shade-field(1 / 9)),
  ),
  stagger(
    start: 1,
    spacing: 1em,
    [*The fold* takes its cut. The binding swallows part of the inner margin.],
    [*The hand* lands on the outer edge. A thumb is two centimetres wide.],
    [*The eye* sees one field, as long as the gap between the blocks stays
     narrow.],
  ),
)

== The four have names

#speaker-note[
  The printer says back, head, fore-edge and tail. Inner, head, outer and foot
  say the same in plainer words.
]

// First link of the chain. Every word that has to survive the flight is a morph
// of its own. A word and a numeral share no glyph, so each pair flies as a whole
// and cross-fades on the way; the box keeps both the same width, or one would be
// squeezed into the other. The notes beside the words are no part of it: they
// change with the slide, which is what should happen to words that mean
// something new.
#let fly(name, body) = morph(name, match: "block", box(width: 92pt, height: 1.15em, align(horizon, body)))

#let rows(..cells) = grid(
  columns: (auto, 1fr),
  column-gutter: 12pt,
  row-gutter: 24pt,
  align: horizon,
  ..cells.pos().chunks(2).map(((big, small)) => (
    text(size: 1.8em, fill: t.accent, big),
    text(fill: t.muted, small))).flatten(),
)

#side-by-side(
  split: (auto, 1fr),
  gutter: 28pt,
  page(([inner], [head], [outer], [foot])),
  {
    rows(
      fly(<m-back>)[inner], [at the fold],
      fly(<m-head>)[head], [above],
      fly(<m-fore>)[outer], [by the thumb],
      fly(<m-tail>)[foot], [below],
    )
    v(1.2em)
    anim(at: 2, enter: "fade-up")[In this order, each one is wider than the one
      before.]
  },
)

== The four have numbers

// Middle link: the same four names, so each name lands on its own numeral and
// not on whichever numeral happens to lie nearest.
#side-by-side(
  split: (auto, 1fr),
  gutter: 28pt,
  page(([2], [3], [4], [6]), upright: true),
  {
    rows(
      fly(<m-back>)[2], [1/9 wide],
      fly(<m-head>)[3], [1/9 high],
      fly(<m-fore>)[4], [2/9 wide],
      fly(<m-tail>)[6], [2/9 high],
    )
    v(1.2em)
    anim(at: 2, enter: "fade-up")[This holds on a page of 2 : 3.]
  },
)

== Two facts, not four

// Each numeral keeps the box it had on the slide before: a flight scales one box
// into the other, and boxes of two widths would stretch the figures on the way.
// So the second box is drawn back over the empty part of the first.
#let pair(a, b) = box(width: 92pt, {
  a
  place(top + left, dx: 0.72em, box(height: 1.15em, align(horizon)[:]))
  place(top + left, dx: 1.24em, b)
})

// Last link, and the reason for having a chain at all: the four numerals
// regroup. A still picture of the two rows would say the same words, but only
// the flight shows that these are the *same* four numbers, read a second way.
#side-by-side(
  split: (auto, 1fr),
  gutter: 28pt,
  page(([2], [3], [4], [6]), upright: true),
  {
    rows(
      pair(fly(<m-back>)[2], fly(<m-fore>)[4]), [across],
      pair(fly(<m-head>)[3], fly(<m-tail>)[6]), [down],
    )
    v(1.2em)
    anim(at: 2, enter: "fade-up", callout(title: [The whole rule])[
      Outer: twice inner. \
      Foot: twice head.
    ])
  },
)

== Two lines and no numbers
#title-above

#speaker-note[
  Draw along with them if there is a board. The point of the slide is that the
  hand never leaves the paper to fetch a number.
]

// A construction is a sequence, so it is built as one: each layer is its own
// `anim` and the earlier ones stay put underneath. A `flipbook` was the
// obvious alternative and is wrong here. It runs on a clock, and this figure
// has to wait for whoever is talking.
#side-by-side(
  split: (auto, 1fr),
  gutter: 26pt,
  stage(
    // Blocks first so that they lie *under* the two lines: the whole claim is
    // that the lines found the block, and a filled rectangle over them would
    // hide the evidence.
    anim(blocks(1 / 9), at: 4, enter: "fade"),
    anim(canon-labels(1 / 9), at: 5, enter: "fade"),
    anim(leaf-diagonal(), at: 2, enter: "fade"),
    anim(spread-diagonal(), at: 3, enter: "fade"),
    anim(carry(1 / 9), at: 4, enter: "fade"),
  ),
  stagger(
    start: 2,
    spacing: 1em,
    [1. The diagonal of one page.],
    [2. The diagonal of both.],
    [3. A point on the first, carried across to the second. That is the block.],
    [Its margins measure #box[*2 : 3 : 4 : 6*].],
  ),
)

== It never picks one block
#title-above

#speaker-note[
  The one block that became customary is the one that is as tall as the page is
  wide. The construction itself does not prefer it.
]

// The same spread three times over, in the same place, with only the block
// changing. Set them side by side instead and the room compares three
// pictures; stacked, there is one picture with one thing moving in it. And
// the thing that does not move is the claim.
#side-by-side(
  split: (auto, 1fr),
  gutter: 26pt,
  alternatives(
    start: 1,
    align: center + horizon,
    plate([a point high on the diagonal],
          blocks(1 / 14), leaf-diagonal(), carry(1 / 14)),
    plate([the customary ninth],
          blocks(1 / 9), leaf-diagonal(), carry(1 / 9)),
    plate([a point further down],
          blocks(1 / 6), leaf-diagonal(), carry(1 / 6)),
  ),
  // "wherever" and not "in all three": this stands outside the `alternatives`,
  // so on paper only the last figure is left and a sentence counting three of
  // them has nothing to count.
  [
    Slide the point along the diagonal. The block changes size.

    #text(size: 1.5em, fill: t.accent)[2 : 3 : 4 : 6]

    stays, wherever the point is.

    #anim(at: 4, enter: "fade-up")[
      No single measurement, but a whole family of pages.
    ]
  ],
)

= The screen

== Three reasons, and the screen has none of them
#title-above

#speaker-note[
  This is the turn. Take it slowly. Nobody argues with the three reasons, and
  nobody has checked lately whether they still apply.
]

#side-by-side(
  split: (auto, 1fr),
  gutter: 26pt,
  // Source of the second morph. A drawing has no glyphs to pair, so `"block"`
  // is stated at both ends rather than left to `"auto"`: the runtime reads the
  // target's setting first, and paging backwards swaps which end that is.
  morph(<sheet>, match: "block", stage(blocks(1 / 9))),
  stagger(
    start: 1,
    spacing: 1em,
    [*No fold.* Nothing disappears into a binding.],
    [*No hand on the page.* It lies on a trackpad and covers nothing.],
    [*No facing page.* The next one replaces this one.],
  ),
)

== What is left when the reasons go
#title-above

#side-by-side(
  split: (auto, 1fr),
  gutter: 26pt,
  // Target of the morph: the spread folds down into the one surface that is
  // left. The flight carries the argument: this object was not replaced, it
  // lost a half.
  morph(<sheet>, match: "block", screen()),
  stagger(
    start: 2,
    spacing: 1em,
    [*The measure.* About sixty characters to a line, however wide the window.],
    [*The foot.* Type hard against the bottom edge looks as if it were falling
     out.],
  ),
)

#v(1em)

#anim(at: 4, enter: "fade")[
  #callout(title: [The question underneath])[
    The ninths were an answer. Copy them onto a screen, and you have copied the
    answer without the question.
  ]
]

// New in typstage 0.7: one short lesson, and then the desk behind it.
//
//   typst compile whats-new.typ whats-new.html --format html --features html
//   typst compile whats-new.typ whats-new.pdf
//   typst compile whats-new.typ handout.pdf --input handout=2
//
// On Typst Universe 0.7.0 follows 0.3.0. This deck shows what came in between,
// to somebody who has a few minutes and a browser. It is not a reference: that
// is `tour.typ` for the functions and the manual for the rest. One thing per
// slide, and wherever it can be, the thing itself and not a picture of it. At
// the foot of a slide stands in grey how it is written, and in red what to try.
// Red is kept for that.
//
// The first seven slides after the title are a lesson: is this die fair? The
// class guesses, throws, collects, and finds out how far a fair die strays. The
// next show what the person at the desk has, with pictures of that same lesson,
// and the last ones the looks of 0.7: the themes, the classroom themes, the
// kinds of box. All numbers are invented.
//
// What only exists once somebody has typed or drawn it -- a filled chart, the
// speaker view, the PDF of a lesson -- stands here as a recording of this very
// deck. How they were made is written down in `medien/PROVENANCE.md`.

#import "@preview/typstage:0.7.0": *

#set text(lang: "en")

// The theme is `lesson`, as it comes with the package; only the title slide is
// drawn here, because the 480 throws belong on it. Red is for what the reader
// can do, blue for data, amber for the twos among them; nothing else is coloured.
#let look = themes.lesson + (body-position: 20pt)
#let red = rgb("#b3321a")
#let blue = look.accent
#let amber = rgb("#f0a202")
#let grey = look.muted

// ── The 480 throws ──────────────────────────────────────────────────────────

#let counts = (76, 85, 79, 81, 81, 78)   // the sums of the recorded table
#let total = counts.sum()

// Coordinates of the model: six columns, five dots wide, one unit per dot.
// Five in a row make 80 dots exactly sixteen rows high.
#let pitch = 11
#let wide = 6 * pitch - 6
#let tall = 22.6
#let slot(face, i) = (face * pitch + calc.rem(i, 5), calc.quo(i, 5) + 0.5)

// Where a dot lies before anybody has sorted it. A jittered grid instead of
// pure chance: chance alone leaves holes and heaps that look like a mistake.
#let hash(i) = calc.rem(calc.abs(calc.sin(i * 12.9898) * 43758.5453), 1)
#let loose = range(total).map(i => {
  let (c, r) = (calc.rem(i, 32), calc.quo(i, 32))
  ((c + 0.15 + 0.7 * hash(i + 1)) * (wide - 1) / 31.5 - 0.3,
   (r + 0.15 + 0.7 * hash(i + 997)) * 21 / 15)
})
// Which number each of them shows. 173 has no factor in common with 480, so
// every throw comes up once and the twos lie scattered over the whole field.
#let faces = {
  let row = counts.enumerate().map(((f, n)) => (f,) * n).flatten()
  range(total).map(i => row.at(calc.rem(i * 173, total)))
}
#let sorted = counts.enumerate().map(((f, n)) => range(n).map(i => slot(f, i))).flatten().chunks(2)

#let dot(x, y, r: 0.36, n: 14) = range(n).map(i => (
  x + r * calc.cos(i * 360deg / n), y + r * calc.sin(i * 360deg / n)))

// ── The look ────────────────────────────────────────────────────────────────

#let key(k) = box(inset: (x: 6pt), outset: (y: 4pt), radius: 4pt, stroke: 0.8pt + red.lighten(35%),
  text(size: 0.86em, k))

// The title slide: the field of the theme, and under it every single throw, the
// twos in amber.
#let opening(t, s, geo) = {
  let k = geo.scale
  place(top + left, rect(width: geo.width, height: geo.height, fill: t.paper))
  place(top + left, rect(width: geo.width, height: 118pt * k, fill: t.accent, inset: (x: 34pt * k, y: 0pt),
    align(left + horizon, text(size: 58pt * k, fill: white, weight: 700)[#s.title <ts-title-slide-title>])))
  place(top + left, dx: 34pt * k, dy: 134pt * k,
    text(size: 25pt * k, fill: t.ink)[#s.subtitle <ts-title-slide-subtitle>])
  place(bottom + left, dx: 34pt * k, dy: -22pt * k, text(size: 21pt * k, fill: t.ink)[
    First a short lesson to try out, then the desk behind it, then the new looks.
    #text(fill: red)[Page on with #key[→]]])
  let w = geo.width - 68pt * k
  let h = 212pt * k
  for (i, p) in loose.enumerate() {
    place(top + left, dx: 34pt * k + w * (p.at(0) + 0.3) / wide, dy: 184pt * k + h * p.at(1) / 21,
      circle(radius: 4pt * k, fill: if faces.at(i) == 1 { amber } else { blue }, stroke: none))
  }
}
#let look = look + (title-slide: opening)

// The foot of a slide, always in the same place: in grey how it is written, in
// red what to try. A slide has one of the two, or both.
#let foot(code: none, ..try) = {
  v(1fr)
  set block(spacing: 0pt)
  if code != none { block(text(size: 18.5pt, fill: grey, raw(code))) }
  if code != none and try.pos().len() > 0 { v(11pt) }
  for t in try.pos() { block(text(size: 20pt, fill: red, t)) }
}

// A piece of a recording, as wide as its column: `at` is its corner and `cut`
// its size, both in pixels of the file, whose full size is `full`. The picture
// needs both its measures: with the width alone Typst fits it into the box and
// centres it.
#let piece(file, full, at, cut, alt, radius: 0pt, line: none) = layout(size => {
  let k = size.width / cut.at(0)
  block(width: size.width, height: cut.at(1) * k, clip: true, radius: radius, stroke: line,
    place(top + left, dx: -at.at(0) * k, dy: -at.at(1) * k,
      image("medien/" + file, width: full.at(0) * k, height: full.at(1) * k, alt: alt)))
})
#let desk = (2360, 1640)   // the speaker view, in pixels
#let room = (2560, 1440)   // the talk window
#let hair = 0.8pt + look.border
#let small(body) = text(size: 18pt, fill: grey, body)

#let sheets = sys.inputs.at("handout", default: none)

#show: presentation.with(
  theme: look,
  title: [New in typstage 0.7],
  subtitle: [480 throws of one die. The 2 (amber) came up 85 times. Is it loaded?],
  transition: "fade",
  transition-duration: 420,
  duration: 520,
  handout: if sheets == none { false } else { int(sheets) },
  // The PDF of a lesson: `--input typstage-annotations=7a.json` sets in what a
  // class wrote. Without the input this line does nothing.
  annotations: p => json(p),
  style: it => { set par(justify: false); it },
)

// ── The lesson ──────────────────────────────────────────────────────────────

== How would you find out? <guess>

#speaker-note[
  / Aim: The class plans the experiment before anybody throws.
  / If nothing comes: "How many throws would convince you?"
]

Somebody hands you a die and says it is loaded.

#textbox("ideas", height: 190pt, size: 25pt, default: "- Throw it many times and count",
  solution: [Many throws, the same number for every group, and a guess written
    down beforehand.])

#foot(code: "#textbox(\"ideas\", default: \"- Throw it many times and count\")")[
  Click into the box and write. Your text is still there after a reload.]

== What would a fair die do? <fair>

#speaker-note[
  / 1: Let somebody say the number before you reveal it.
]

#solution[No. Exactly 80 each time would be suspicious.]

480 throws, six numbers, none of them favoured.

#v(1fr)
#align(center, text(size: 46pt)[
  $480 / 6 = #gap("times")[$80$]$
  #h(56pt)
  $1 / 6 approx #gap("share")[$16.7 thin %$]$
])
#v(0.8fr)

Does every number come up exactly that often? #gap("exactly", width: 9em)

#foot(code: "$480 / 6 = #gap(\"times\")[$80$]$")[
  Tap the first two lines, or press #key[1] and #key[2]. The third has no
  answer: tap it and type.]

== Draw what you expect <expect>

// The area stands again beside the result, and a drawing is not scaled: both
// slides take it from here, in the same size.
#let expectation = ink-area("expectation", width: 400pt, height: 240pt,
  grid: (x: (0, 6.9), y: (0, 29), step: (1, 5), equal: false,
    labels: ([], [%])),
  solution: [Six bars of about the same height, near 17 %, but not exactly equal.])

#speaker-note[
  / 1: Everybody draws six bars. No numbers yet.
  / Then: Leave the drawing. It stands again beside the result.
]

#side-by-side(split: (1fr, 400pt), gutter: 30pt, align: top,
  [
    480 throws: how high will the six bars be?

    What you draw stays on the area. You meet it again beside the result.
  ],
  expectation,
)

#foot(code: "#ink-area(\"expectation\", grid: (x: (0, 6.9), y: (0, 29), step: (1, 5), equal: false))")[
  Press #key[n] for the speaker view and draw on the slide there.]

== Six groups, 80 throws each <throw>

#speaker-note[
  / 1: Four minutes. Each group calls out its six numbers.
  / Values: Open the sheet, type, `Enter` moves on.
  / Result: Ask for a guess first, then show it.
]

#let dice = collection("Dice", fields: range(1, 7), groups: 6, total: 80)

#side-by-side(split: (1.15fr, 1fr), gutter: 34pt, align: top,
  data-table(dice, height: 246pt),
  bar-chart(dice, percent: true, reference: 1/6, height: 246pt),
)

#foot(code: "#let dice = collection(\"Dice\", fields: range(1, 7), groups: 6, total: 80)\n#data-table(dice)  #bar-chart(dice, percent: true, reference: 1/6)")[
  In the speaker view: "Values", six numbers for group 1 (80 in total), then "Result".]

== You see numbers, the class sees ticks <covered>

#speaker-note[
  Nothing covered is in the talk window, not even hidden. An outlier can be left
  out, and the number of groups set to what the day brings. The optional Mac app
  can also read the values from a CSV file.
]

// The pieces are cut so that both are equally high.
#side-by-side(split: (294pt, 1fr), gutter: 84pt, align: top,
  [
    #piece("whats-new/values-desk.png", desk, (1432, 112), (908, 730), radius: 7pt,
      "The value sheet in the speaker view: four groups complete, group 5 being typed")
    #v(10pt, weak: true)
    #small[At the desk: group 5 comes in.]
  ],
  [
    #piece("whats-new/values-room.png", room, (85, 282), (1270, 750),
      "The same table in the room: ticks for groups 1 to 4, no numbers")
    #v(10pt, weak: true)
    #small[On the wall at the same moment.]
  ],
)

#v(1fr)
Until you press "Result" there is time for a guess.

#v(4pt)
#small[Both pictures are recordings of the slide before, with invented numbers.]

== What six groups threw <result>

#speaker-note[
  / 1: "Which number would you bet on now?"
  / Compare: Where was our drawing too high, where too low?
]

#side-by-side(split: (400pt, 1fr), gutter: 30pt, align: top,
  [
    #expectation
    #v(10pt, weak: true)
    #small[What you drew. Empty? Go back three slides.]
  ],
  [
    #piece("whats-new/result-room.png", room, (1400, 300), (1072, 760),
      "Bar chart after Result: the bars between 15.8 and 17.7 per cent, a dashed line at one sixth")
    #v(10pt, weak: true)
    #small[After "Result". The numbers are invented.]
  ],
)

#v(1fr)
The 2 is ahead: 85 throws instead of 80. *Is that a lot?*

== How far does a fair die stray? <stray>

#speaker-note[
  / 1: Every dot is one of the 480 throws.
  / 2: Our numbers. The line marks 80. Ask: "Would you call this die loaded?"
  / 3: Now the computer throws a fair die, 480 times every four seconds. Watch
    the highest number.
  / Answer: The standard deviation of one number is about 8.
]

// Every dot is a group of its own, so the browser can move it. `phase` 0 leaves
// the dots loose, 1 sorts them into the class's columns, 2 throws again and
// again. Only the class's own throws have amber twos, so the third step crosses
// over to the second view, in which every dot is blue. The numbers come from a
// small generator with a fixed start: every talk sees the same throws.
//
// The counts over the columns change with every throw. Text on the canvas would
// take a font of the machine that presents, so each digit is a line of its own.
#let digits = {
  let round(cx, cy, rx, ry, a, b, n: 14) = range(n + 1).map(i => {
    let w = (a + (b - a) * i / n) * 1deg
    (cx + rx * calc.cos(w), cy + ry * calc.sin(w))
  })
  (
    "0": round(0.4, 0.65, 0.36, 0.65, 90, 450, n: 24),
    "1": ((0.12, 1.02), (0.46, 1.3), (0.46, 0)),
    "2": round(0.4, 0.92, 0.35, 0.38, 165, -40) + ((0.04, 0), (0.78, 0)),
    "3": round(0.38, 0.97, 0.32, 0.33, 150, -80) + round(0.38, 0.35, 0.37, 0.35, 85, -150),
    "4": ((0.6, 0), (0.6, 1.3), (0.02, 0.4), (0.8, 0.4)),
    "5": ((0.7, 1.3), (0.16, 1.3), (0.1, 0.7)) + round(0.38, 0.42, 0.37, 0.42, 120, -150),
    "6": ((0.62, 1.3), (0.2, 0.75)) + round(0.4, 0.4, 0.36, 0.4, 150, 510, n: 20),
    "7": ((0.04, 1.3), (0.76, 1.3), (0.28, 0)),
    "8": round(0.4, 0.97, 0.3, 0.33, -90, 270, n: 18) + round(0.4, 0.32, 0.37, 0.32, 90, -270, n: 18),
    "9": ((0.18, 0), (0.6, 0.55)) + round(0.4, 0.9, 0.36, 0.4, -30, 330, n: 20),
  )
}
#let pen = (paint: look.ink, thickness: 0.15)
#let throws = {
  for (i, p) in loose.enumerate() {
    shape(dot(..p), group: "d" + str(i), paint: (
      (view: 0, fill: if faces.at(i) == 1 { amber } else { blue }), (view: 1, fill: blue)))
  }
  shape((-0.9, 16), (wide - 0.1, 16), closed: false, group: "line",
    stroke: (paint: look.ink, thickness: 0.09))
  for f in range(6) { for k in range(3) {
    shape(..digits.at("0"), closed: false, group: "n" + str(f) + str(k), stroke: pen)
  }}
}
#let motion = ```js
const N = m.data.loose.length, clamp = m.clamp;
const slot = (f, i) => [f * m.data.pitch + i % 5, Math.floor(i / 5) + .5];
// The columns for a list of faces, one place per dot.
const places = faces => { const n = [0, 0, 0, 0, 0, 0]; return faces.map(f => slot(f, n[f]++)); };
const dice = () => Array.from({ length: N }, () => {
  m.run.seed = (m.run.seed * 48271) % 2147483647; return Math.floor(m.run.seed / 2147483647 * 6); });
const go = (to, n) => { m.run.from = m.run.to; m.run.to = to; m.run.n = n; m.run.t = m.reduced ? 9 : 0; };
const at = i => {
  const p = m.ease(clamp((m.run.t - .7 * ((i * 61) % N) / N) / .9, 0, 1));
  const a = m.run.from[i], b = m.run.to[i];
  return [a[0] + (b[0] - a[0]) * p, a[1] + (b[1] - a[1]) * p + (a === b ? 0 : 5 * p * (1 - p))];
};
// A number over its column: every digit is one line, `n<column><place>`.
const digits = m.data.digits;
const write = (f, n, y) => {
  const z = String(n), left = f * m.data.pitch + 2 - (z.length * 1.05 - .25) / 2;
  for (let k = 0; k < 3; k++) {
    m.fade("n" + f + k, k < z.length ? clamp((m.run.t - 1.5) / .3, 0, 1) : 0);
    if (k < z.length) m.outline("n" + f + k, digits[z[k]].flatMap(p => [left + k * 1.05 + p[0], y + p[1]]));
  }
};
const show = s => {
  if (s.phase === 0) return go(m.data.loose, null);
  const faces = s.phase === 1 ? m.data.faces : dice(), n = [0, 0, 0, 0, 0, 0];
  for (const f of faces) n[f]++;
  go(places(faces), n);
};
return {
  start: s => { m.run = { seed: 1234, t: 9, from: m.data.loose, to: m.data.loose, n: null };
    if (s.phase) { show(s); m.run.t = 9; } },
  change: s => show(s),
  step: (dt, s) => { m.run.t += dt; if (s.phase === 2 && m.run.t > 4 && !m.reduced) show(s); },
  draw: s => {
    for (let i = 0; i < N; i++) { const p = at(i), q = m.data.loose[i]; m.move("d" + i, p[0] - q[0], p[1] - q[1]); }
    m.fade("line", s.phase ? 1 : 0);
    for (let f = 0; f < 6; f++) {
      if (m.run.n) write(f, m.run.n[f], Math.max(16, Math.ceil(m.run.n[f] / 5)) + .7);
      else for (let k = 0; k < 3; k++) m.fade("n" + f + k, 0);
    }
  }
};
```.text

// One unit is 10.6 pt. The numbers under the columns are set by Typst.
#let unit = 10.6pt
#align(center, block(width: (wide + 2) * unit, align(left)[
#model("throws", throws, height: (tall + 1) * unit, motion: motion, toggle: false,
  camera: (-1.5, -0.5, wide + 0.5, tall + 0.5), edges: 0,
  data: (loose: loose, faces: faces, pitch: pitch, digits: digits),
  state: (phase: 0),
  steps: ((2, (phase: 1)), (3, (phase: 2, view: 1))),
  still: (pose: shapes => {
    let moved = sorted.enumerate().map(((i, p)) =>
      shape(dot(..p), fill: if i >= counts.at(0) and i < counts.at(0) + counts.at(1) { amber } else { blue })).flatten()
    let over = counts.enumerate().map(((f, n)) => str(n).clusters().enumerate().map(((k, z)) =>
      shape(..digits.at(z).map(((x, y)) => (f * pitch + 1.075 + k * 1.05 + x,
        calc.max(16, calc.ceil(n / 5)) + 0.7 + y)), closed: false, stroke: pen))).flatten()
    moved + shapes.slice(total, total + 1) + over
  }))
#v(2pt, weak: true)
#anim(at: 2, enter: "fade", block(width: 100%, height: 20pt, for f in range(6) {
  place(top + left, dx: (f * pitch + 3.5) * unit - 20pt,
    box(width: 40pt, align(center, strong(str(f + 1)))))
}))
]))

#text(size: 21pt, alternatives(start: 1,
  [Every dot is one throw, the twos in amber. #text(fill: red)[Page on to sort them.]],
  [Our class, sorted. The line marks 80, and the 2 stands five throws above it.],
  [A fair die, thrown again every four seconds. In about 97 of 100 such experiments
    some number comes up 85 times or more. *85 is no evidence.*],
))

// ── The desk ────────────────────────────────────────────────────────────────

== Behind it: your side of the talk <desk>

#speaker-note[
  This is your note. Only you see it.

  "Solution" above the note opens the model solution of the slide. A table or a
  figure in the note stands in a field of its own.
]

#solution[Here stands what only you should know: `#solution[..]` in the deck.]

#side-by-side(split: (1.2fr, 1fr), gutter: 30pt, align: top,
  piece("whats-new/desk.png", desk, (0, 0), desk, radius: 9pt,
    "The speaker view of the slide before: the sorted dots with a ring drawn round the twos, the note with step 2 enlarged, the next step, and the bar"),
  [
    #set text(size: 20pt)
    #set list(spacing: 0.8em)
    - Your note stands beside the slide, in a talk as in a lesson. The line for the
      step you are on is large.
    - A model solution waits there too.
    - Every button keeps its place. One that does nothing on this slide is pale:
    #v(4pt)
    #piece("whats-new/desk.png", desk, (1476, 1480), (590, 134), radius: 7pt,
      "Part of the bar: Gap, Values and Result pale, Clock bright")
  ],
)

#foot(code: "#speaker-note[/ 2: Our numbers.]   #solution[..]")[
  Press #key[n]: this slide has a note and a solution.]

== Mark what matters <marker>

#speaker-note[
  / 1: Yellow for what is given, green for what is asked.
  / Eraser: It takes a whole stroke, or only the spot you rub.
]

#v(1fr)
#text(size: 32pt)[
  #set par(leading: 0.85em)
  A die is thrown 480 times. The 2 comes up \
  85 times, the 1 only 76 times. \
  Is the die loaded?
]
#v(1fr)
#block(width: 440pt, piece("whats-new/marker.png", desk, (690, 1478), (710, 124), radius: 7pt,
  "The bar with four highlighter colours, the highlighter, the eraser and undo"))
#v(10pt, weak: true)
#small[Four colours, highlighter, eraser, undo. The sliders open more colours, one of them your own.]

#foot[In the speaker view: #key[⇧M], then stroke over the text.]

== A board is always there <board>

#speaker-note[
  Squares, lines, dots, axes or blank, as many boards as you like. "Next" closes
  the board and stays on the step.
]

#side-by-side(split: (1fr, 1.9fr), gutter: 30pt, align: top,
  [
    When a question needs room, lay an empty board over the slide.

    You prepare nothing in the deck.
  ],
  piece("whats-new/board.png", room, (0, 0), (2560, 1260), radius: 5pt, line: hair,
    "A board with squares: a number line from 72 to 88 with the six counts of the class as dots, all of them inside"),
)

#foot[Press #key[⇧B], then draw in the speaker view. #key[⇧B] again brings the slide back.]

== One deck, several classes <classes>

#speaker-note[
  Strokes, texts, gaps, boards and values belong to the class. In a browser they
  lie in its storage; "Save file" makes them permanent. `⇧K` in the talk window
  opens the choice there, for everybody to see.
]

#side-by-side(split: (1fr, 1.04fr), gutter: 36pt, align: top,
  [
    7a and 7b get the same slides and never see each other's writing.

    Next lesson everything is back where it was.

    Choose in the speaker view, and the name of the class stays off the wall.
  ],
  piece("whats-new/class.png", desk, (1436, 116), (896, 664), radius: 9pt,
    "The sheet Class: 7a is chosen and saved, beside it 7b and No class, below them New class, Save file and Load file"),
)

#foot[In the speaker view: #key[⇧K], then create a class.]

== The lesson becomes a PDF <pdf>

#speaker-note[
  "More", then "Lesson as PDF". In a browser you print it or copy a command for
  Typst; the pages here come from that command. Notes and solutions are never in it.
]

// Three of the pages, one of them large enough to read.
#let page(n, alt) = box(stroke: hair, image("medien/whats-new/lesson-" + str(n) + ".png", width: 100%, alt: alt))
#v(-6pt)
#grid(columns: (2.08fr, 1fr), column-gutter: 14pt,
  page(4, "The slide with the filled table and chart"),
  stack(spacing: 13pt,
    page(5, "The task with the highlighter"),
    page(6, "The board with the number line")),
)

#foot[All that stood on the wall. In the speaker view: "More", then "Lesson as PDF …".]

// ── Around it ───────────────────────────────────────────────────────────────

== The same with measurements <measure>

#speaker-note[
  "counts" in the sheet leaves a slip out of chart and line without deleting it.
]

// The one recording that is not from this lesson: a die has no second quantity.
#v(-10pt)
#align(center, block(width: 590pt,
  piece("pult-result-line.png", room, (80, 340), (2400, 935),
    "Five measurements of a spring as a table and as points, with the line s = 2.90 F")))

Type the pairs, press "Result". The line of best fit is under "Details".

#foot(code: "#let spring = collection(\"Spring\", multiple: true,\n  fields: (number-field(\"F\", unit: [N]), number-field(\"s\", unit: [cm])))\n#scatter-chart(spring, fit: \"proportional\")")

== Five new looks for any talk <looks>

#speaker-note[
  The old themes are kept under `themes.legacy`. They get no new features.
]

// Pieces of `assets/themes.png`, the picture the README shows: one slide in all
// five. `bau-themenbild.py` makes it, so it never shows an old look.
#let shots(file, full, size, at, names, width, gap: 8pt) = grid(
  columns: (width,) * 3, column-gutter: 16pt, row-gutter: gap,
  ..names.zip(at).map(((name, (x, y))) => {
    let k = width / size.at(0)
    set block(spacing: 5pt)
    block(width: width, height: size.at(1) * k, clip: true, stroke: hair,
      place(top + left, dx: -x * k, dy: -y * k, image("../assets/" + file,
        width: full.at(0) * k, height: full.at(1) * k, alt: "The same slide in the theme " + name)))
    block(text(size: 19pt, name))
  }))

#shots("themes.png", (1988, 1873), (940, 528), ((36, 36), (1012, 36), (36, 1261)),
  ("default", "lesson", "stage"), 230pt)
#v(4pt)
#side-by-side(split: (476pt, 1fr), gutter: 24pt, align: top,
  shots("themes.png", (1988, 1873), (940, 528), ((1012, 648), (36, 648)), ("editorial", "night"), 230pt),
  [
    #set text(size: 22pt)
    This deck is set in `lesson`.

    An old deck keeps its look: `theme: "legacy.lesson"`
  ])


== Nine that match your worksheets <classroom>

#speaker-note[
  The worksheets come from the Typst package `arbeitsblatt`; its themes have the
  same names. The class code sets the subject colour and the line above the title.
]

#side-by-side(split: (536pt, 1fr), gutter: 24pt, align: top,
  shots("themes-classroom.png", (2000, 1325), (626, 353),
    ((31, 31), (687, 31), (1343, 31), (31, 462), (687, 462), (1343, 462), (31, 894), (687, 894), (1343, 894)),
    ("klar", "atlas", "skizze", "labor", "kontur", "leiste", "riso", "bauhaus", "siegel"), 160pt, gap: 5pt),
  [
    #set text(size: 22pt)
    Same name, same look: the package `arbeitsblatt` has these nine for paper.

    #strong[#subject-line("PH-09")] \
    One code sets this line and the colour of the subject.

    #text(size: 18.5pt, fill: grey, raw("theme: \"labor\",\nclass: \"PH-09\""))
  ],
)

== A box says what it is <boxes>

#speaker-note[
  Colour, symbol and caption come from `kind:`. A `title:` of your own replaces
  the caption. The words follow the language of the deck.
]

#v(1fr)
#grid(columns: (1fr, 1fr), column-gutter: 18pt, row-gutter: 14pt,
  callout(kind: "question")[Is 85 a lot?],
  callout(kind: "experiment")[Six groups, 80 throws each.],
  callout(kind: "tip")[Write your guess down first.],
  callout(kind: "warning")[80 each time is not normal.],
  callout(kind: "memo")[$480 / 6 = 80$],
  callout(kind: "conclusion")[85 is no evidence.],
)

#foot(code: "#callout(kind: \"question\")[Is 85 a lot?]")[
  Fifteen kinds in all. Set `lang: "de"`, and "Remember" reads "Merke".]

== A theme for riddles: siegel <siegel>

#speaker-note[
  / The line: LV WKLV GLH IDLU is "Is this die fair".
  / Fonts: They are not in the package. Typst names one that is missing.
]

#let shot(name, alt) = box(stroke: hair, image("medien/whats-new/" + name + ".png", width: 100%, alt: alt))
#side-by-side(split: (1.35fr, 1fr), gutter: 26pt, align: top,
  shot("siegel-1", "The title slide in siegel: parchment, a cipher disk, the title once more in Caesar's cipher"),
  [
    Under the title stands:
    #block(above: 16pt, below: 18pt,
      text(size: 25pt, weight: "bold", tracking: 1.2pt)[LV WKLV GLH IDLU?])
    Every letter is moved on by three.
    #v(8pt)
    #grid(columns: (1fr, 1fr), column-gutter: 12pt,
      shot("siegel-2", "A section slide in siegel, on dark ground"),
      shot("siegel-3", "An ordinary slide in siegel, with a wax seal as its number"))
  ],
)

#foot(code: "#show: presentation.with(theme: \"siegel\", ..)")[Can you read the line?]

== What you keep, what you hand out <audience>

#speaker-note[
  `students` takes out notes and solutions, nothing else. The answer of a gap can
  still be read in the source of the HTML; in the PDF gaps are empty.
]

#let sheet(who, alt) = box(image("medien/whats-new/handout-" + who + ".png", width: 100%, alt: alt))
#side-by-side(split: (1fr, 1fr), gutter: 30pt, align: top,
  [
    *For you:* answers, notes, solutions
    #v(10pt, weak: true)
    #sheet("teacher", "The teacher's handout: the slide with its gaps filled, under it the note and the solution")
  ],
  [
    *For the class:* gaps, room to write
    #v(10pt, weak: true)
    #sheet("students", "The students' handout: the same slide with empty gaps, under it ruled lines")
  ],
)

#foot(code: "#show: presentation.with(handout: 2, ..)\ntypst compile deck.typ you.pdf   --input typstage-audience=teacher\ntypst compile deck.typ class.pdf --input typstage-audience=students")

== Where to go from here <upgrade>

#speaker-note[
  The full list for the way from 0.3.0 stands in the changelog under "When you
  upgrade".
]

#text(size: 25pt, raw("#import \"@preview/typstage:0.7.0\": *", lang: "typ"))
#v(2pt)

*Coming from 0.3.0?* Usually this line is all you change.

#[
  #set text(size: 21pt)
  #set list(spacing: 0.75em)
  - *The old look* is one word away: `theme: "legacy.lesson"`.
  - *New names* such as `gap` and `model`: import a package that has the same
    one after typstage.
  - *Mistakes that used to pass* stop the build and say what to write instead.
  - *Esc* only closes. The overview opens with #key[o].
]

#v(1fr)
#let to(where, body) = link("https://loewe1000.github.io/typstage/" + where, underline(body))
*New to typstage?* The #to("en.html")[manual] begins with a first deck. \
The #to("beispiele/tour.html")[tour] shows the functions one by one.

// A lesson that is mostly the class working, and a deck that knows how long.
//
//   typst compile unterrichten.typ unterrichten.html --format html --features html
//   typst compile unterrichten.typ unterrichten.pdf
//
// Fermi questions: how do you get within a factor of ten of a number nobody
// looked up? The hour is four short bursts of work with a little talk between
// them, and the deck's job is to say how long each burst was meant to be --
// that is what `class-clock` is for.
//
// It starts nothing. `Shift+T` offers the number, the teacher confirms or
// changes it, and only then does the clock run: the deck knows how long the
// task was planned for, the room decides how long it gets. Faster still, and
// without a second window at all: a digit. `5` starts five minutes on the
// spot. Both start the same pinned clock -- it stands *on* the slide instead
// of over it, so the task stays readable while it counts, and paging ahead
// does not end it. The notes say which key each burst wants; the ten-minute
// one is more than a digit holds and goes through `Shift+T`.
//
// And one sound: `a` blows the horn at the end, the signal to pack away. The
// file is `medien/airhorn.mp3` and has to travel beside the HTML.
//
// Written for somebody who holds it: every working slide carries the minutes,
// a note, and nothing the class has to wait for.

#import "@preview/typstage:0.7.0": *

#let t = themes.lesson
#let zahl = t.accent
#let leise = t.muted

#show: presentation.with(
  theme: t,
  title: [How Many Piano Tuners?],
  subtitle: [Getting within a factor of ten of a number nobody looked up],
  author: [Maths · Mr Okonkwo],
  date: [12 March 2026],
  transition: "fade",
  // The planned length of the hour. The presenter view compares it with the
  // time actually spent and says whether the lesson is ahead or behind.
  duration: 45,
  // Wie die Uhr im Raum gelesen wird. Ein Sekundentakt zieht den Blick jedes
  // Mal von der Aufgabe weg, während die Klasse rechnet; alle fünf Sekunden
  // ist ruhig genug, um sie im Vorbeisehen zu lesen. Die letzte Stufe zählt
  // trotzdem einzeln, damit niemand zu früh aufhört.
  //
  // Das Horn auf `a`. Es klingt im Raum und nur dort, gleich in welchem
  // Fenster die Lehrkraft die Taste drückt.
  room: (clock: (step: 5), sounds: (a: "medien/airhorn.mp3")),
)

// ═══════════════════════════════════════════════════════════════════════════
//  The drawings
// ═══════════════════════════════════════════════════════════════════════════

// A strip of piano keys, two and a half octaves, drawn with rectangles.
#let keyboard(height: 118pt) = layout(room => {
  let n = 18
  let w = room.width / n
  block(width: 100%, height: height, {
    for i in range(n) {
      place(dx: i * w, rect(width: w, height: 100%, fill: white,
        stroke: 1.2pt + t.ink, radius: (bottom: 4pt)))
    }
    for i in range(n - 1) {
      // No black key between E and F, nor between B and C.
      if calc.rem(i, 7) not in (2, 6) {
        place(dx: (i + 1) * w - 0.3 * w, rect(width: 0.6 * w, height: 62%,
          fill: t.ink, stroke: none, radius: (bottom: 3pt)))
      }
    }
  })
})

// So many people, side by side: alone, a pair, a four.
#let people(n) = stack(dir: ltr, spacing: 5pt, ..range(n).map(_ => box(width: 30pt, height: 58pt, {
  place(top + center, circle(radius: 10pt, fill: zahl, stroke: none))
  place(top + center, dy: 24pt, rect(width: 30pt, height: 34pt, fill: zahl, stroke: none,
    radius: (top: 13pt, bottom: 3pt)))
})))

// A burst of work: the task on the left, on the right who does it and how long.
// Every working slide is built this way, so the class finds the two answers at
// the same spot each time.
#let task(body) = block(inset: (bottom: 9pt), text(size: 1.55em, weight: 700, {
  set par(leading: 0.45em)
  body
}))
#let burst(n, who, minutes, body) = side-by-side(
  split: (1fr, 190pt), gutter: 24pt, align: horizon,
  callout(title: [Your turn], inset: (x: 22pt, y: 20pt), text(size: 1.1em, body)),
  align(center, stack(
    people(n), 14pt,
    text(size: 1.1em, weight: 700, who), 24pt,
    text(size: 3.4em, weight: 700, fill: zahl, top-edge: "cap-height",
      bottom-edge: "baseline", str(minutes)), 12pt,
    [minutes],
  )),
)

// ═══════════════════════════════════════════════════════════════════════════
//  What the question is

= The question

== A number nobody looked up

#speaker-note[
  Do not solve it. The point of the next forty minutes is that they solve it,
  badly, four times over, and that the fourth time is close.
]

#keyboard()

#v(0.5em)

#text(size: 1.6em, weight: 700)[How many piano tuners work in this city?]

#anim(at: "2-")[
  Nobody in this room knows. Nobody is going to look it up.
]

// The blank line matters: without it the two sentences are one paragraph and run
// together on paper.
#anim(at: "3-")[
  By the end of the hour we have a number, close enough to argue about.
]

== The rule of the game

#speaker-note[
  Two minutes, no more -- press `2`. They will want to start guessing; let
  them, but the rule has to be said out loud first or the whole hour turns
  into a quiz.
]

#class-clock(2)

#stagger(dim: true)[
  - Break the question into smaller ones you *can* estimate.
  - Every estimate may be wrong by a factor of two.
  - Say your number out loud, even if it sounds silly.
]

#v(0.7em)

// What "a factor of two" allows, on a scale where doubling is always the same
// distance.
#let scale(at, tag, main: false) = place(dx: at, box(width: 0pt, align(center, box(width: 120pt, {
  place(top + center, dy: if main { 9pt } else { 15pt }, circle(radius: if main { 13pt } else { 7pt }, fill: zahl, stroke: none))
  place(top + center, dy: 42pt, text(weight: if main { 700 } else { 400 }, size: if main { 1.2em } else { 1em }, tag))
}))))
#callout(kind: "example", title: [Say the true number were 1000])[
  #layout(room => block(width: 100%, height: 74pt, {
    let m = room.width / 2
    place(dy: 21pt, rect(width: 100%, height: 2.5pt, fill: t.border, stroke: none))
    place(dx: m - 220pt, dy: 18pt, rect(width: 440pt, height: 8.5pt, fill: zahl.lighten(55%), stroke: none))
    scale(m - 220pt, [500 is fine])
    scale(m, [1000], main: true)
    scale(m + 220pt, [2000 is fine])
  }))
]

// ═══════════════════════════════════════════════════════════════════════════
//  The four bursts

= Four goes at it

== First go: alone

#speaker-note[
  Eight minutes, alone, on paper: press `8`. Walk the room and say nothing.
  This is the burst where the clock matters most -- they will look up at it,
  and it should be on the slide with the task, not over it.
]

#class-clock(8)

#burst(1, [Alone], 8)[
  #task[Write down every smaller question you would
  need to answer.]

  No talking, no looking across.
]

== Second go: in pairs

#speaker-note[
  Five minutes, `5`. Pairs, not fours -- in a four one person writes and three
  watch. The instruction to *compare lists* rather than agree on one is the
  whole difference.
]

#class-clock(5)

#burst(2, [In pairs], 5)[
  #task[Compare your lists. \ Do not agree on one.]

  #stagger[
    - Which questions did you both write down?
    - Which did only one of you see?
  ]
]

== What the room found

#speaker-note[
  No clock here: this is the talking part, and it takes as long as it takes.
  Collect on the board. Expect population, pianos per household, tunings per
  year, tunings per day.
]

#text(size: 1.3em, weight: 700)[Which smaller questions did you find?]

#v(0.5em)

// Four empty boxes in the shape of the calculation. The questions come from the
// class; the pen in the speaker view (`m`) writes them in.
#let slot = rect(width: 100%, height: 140pt, radius: 6pt, fill: white,
  stroke: 1.6pt + zahl, inset: 10pt, align(center + top, text(size: 0.8em, fill: leise)[How many …?]))
// The signs give the method away, so they come with the answer and not before.
#let sign(s) = anim(at: "2-", enter: "fade", text(size: 1.5em, weight: 700, fill: zahl, s))
#grid(
  columns: (1fr, auto, 1fr, auto, 1fr, auto, 1fr), column-gutter: 9pt, align: horizon,
  slot, sign[×], slot, sign[×], slot, sign[÷], slot,
)

#v(0.5em)

#anim(at: "2-")[
  Three of them multiply. The last one says what a single tuner can do.
]

== Third go: put numbers on them

#speaker-note[
  Ten minutes, in fours now, because the arithmetic is worth arguing over.
  Ten is more than a digit holds: `Shift+T` in the speaker view, then 10. This
  is the longest burst of the hour, and the one where somebody will discover
  their factor-of-two rule was generous.
]

#class-clock(10)

#burst(4, [In fours], 10)[
  #task[Guess a number for each question. Then
  calculate.]

  Wrong by a factor of two is fine. Wrong by a factor of ten is worth asking out
  loud.
]

// ═══════════════════════════════════════════════════════════════════════════
//  Landing it

= What we got

== The number

#speaker-note[
  Take three answers, write all three, and do not rank them. The interesting
  thing is the *spread*, and the spread is the lesson.
]

#text(size: 1.3em, weight: 700)[Three groups, three numbers. Where do they lie?]

#v(0.6em)

// Every step along this line is ten times the one before. The three answers are
// marked with the pen; the band then shows how far apart they may be.
#layout(room => {
  let step = (room.width - 80pt) / 3
  block(width: 100%, height: 124pt, {
    place(dx: 40pt + step * 0.85, dy: 0pt, anim(at: "2-", block(width: step, height: 80pt,
      fill: zahl.lighten(78%), radius: 6pt, inset: (top: 12pt),
      align(center + top, text(fill: zahl, weight: 700)[a factor of ten]))))
    place(dy: 78pt, rect(width: 100%, height: 3pt, fill: t.ink, stroke: none))
    for (i, tag) in ("1", "10", "100", "1000").enumerate() {
      place(dx: 40pt + i * step - 1.5pt, dy: 68pt, rect(width: 3pt, height: 23pt, fill: t.ink, stroke: none))
      place(dx: 40pt + i * step - 40pt, dy: 98pt, box(width: 80pt, align(center, text(weight: 700, tag))))
    }
  })
})
#align(center, text(fill: leise)[piano tuners in this city])

#v(0.3em)

#anim(at: "3-", callout(kind: "conclusion", title: [What the method promises])[
  All three answers in one band this wide. No more than that.
])

== Last go: what would you check first?

#speaker-note[
  Four minutes, `4`, and then the bell. They should leave with the one number
  they most distrust, not with an answer.
]

#class-clock(4)

#burst(1, [Alone], 4)[
  #task[Of all your guesses, which one would you look
  up first?]

  One sentence on a slip of paper.
]

// No title on purpose. Under `themes.lesson` the running header -- slide
// number, section, hairline -- goes with the title, so the last slide is the
// sentence and nothing else.
==

#speaker-note[
  When the four minutes are up, press `a`. The class knows the sound, and
  nobody has to shout over the scraping of chairs.
]

#v(1fr)
#align(center, text(size: 4em, weight: 700, fill: zahl)[Time is up.])
#v(-0.6em)
#align(center, text(size: 1.4em)[Slips on the desk by the door.])
#v(1fr)

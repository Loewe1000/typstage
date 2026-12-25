// Ein Textfeld, in das während des Vortrags geschrieben wird.
//
//   typst compile --root . examples/textfeld.typ textfeld.pdf
//   typst compile --root . --format html --features html examples/textfeld.typ textfeld.html

#import "@preview/typstage:0.7.0": *

#set text(lang: "de")

#show: presentation.with(
  theme: "klar",
  title: [Wohin geht der Wandertag?],
  subtitle: [Mitschreiben in Textfeldern],
)

== Zwei offene Fragen

#speaker-note[
  Ins Feld tippen und schreiben, mit Esc beenden. Der Text steht gleichzeitig im
  Saal und in der Sprecheransicht.
]

#side-by-side(
  split: (1fr, 1fr),
  gutter: 24pt,
  [
    #text(1.15em)[*Was ist uns wichtig?*]
    #textbox("mitnehmen", height: 270pt)
  ],
  [
    #text(1.15em)[*Was ist noch unklar?*]
    #textbox("unklar", height: 270pt)
  ],
)

== Ideen sammeln

#speaker-note[
  Sternchen, Rauten und Spiegelstriche setzt das Feld selbst: Überschrift, fett,
  kursiv, Liste.
]

// Die Vorgabe steht in beiden Feldern dieses Namens, solange niemand schreibt.
#let ideen = ```md
# Unsere Ideen
- **Kletterpark**: Preis erfragen
- **Zoo**: mit Führung
  - *Treffpunkt* am Bahnhof
```

#textbox(
  "ideen",
  height: 1fr,
  size: 28pt,
  alt-font: "Courier New",
  default: ideen,
)
// Platz für die Foliennummer unter dem Feld.
#v(14pt)

== Erst beim zweiten Klick

#callout(kind: "question")[
  #text(1.25em, weight: 700)[Welche Idee kostet am wenigsten?]
]

#v(0.4em)

#textbox("meinung", at: 2, height: 195pt, size: 28pt)

== Dasselbe Feld noch einmal

#callout(kind: "info", title: [Gleicher Name, gleicher Text])[
  Was bei „Ideen sammeln“ steht, steht auch hier.
]

#v(0.4em)

#textbox("ideen", height: 215pt, size: 28pt, default: ideen)
